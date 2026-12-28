/// Compact, dependency-free PDF report writer for static audit summaries.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'apk_audit.dart';

/// Generates plain searchable PDF text, not raw source or credential values.
class PdfReport {
  static const _width = 52;
  static const _linesPerPage = 44;

  /// Convert report metadata to a paginated PDF with standard Helvetica.
  static Uint8List render(AuditReport report) {
    final lines = <String>[
      'RevAPK - Static audit report',
      'File: ${report.fileName}', 'SHA-256: ${report.sha256}',
      'Entries: ${report.entries.length}',
      'Package: ${report.manifest?.packageName ?? "unknown"}',
      'SDK: ${report.manifest?.minSdk ?? "?"} / ${report.manifest?.targetSdk ?? "?"}',
      'Framework: ${report.frameworks.join(", ")}',
      'ABI: ${report.abis.join(", ")}',
      'Configuration indicators: ${report.riskScore}/100 (heuristic)', '',
      ...report.risks.map((v)=>'- $v'), '',
      'Protection Map (static indicator strength, not bypass/runtime status)',
      for(final layer in report.layers) ...[
        '${layer.name}: ${layer.score}/100',
        ...layer.evidence.map((v)=>'  - $v'),
      ],
      '', 'Extended audit:',
      'DEX symbol tables: ${report.extended.dex.length}',
      'ELF headers: ${report.extended.elf.length}',
      'Files with redacted credential indicators: ${report.extended.secretIndicators.length}',
      'Warnings: ${report.warnings.length + report.extended.warnings.length}',
      ...report.warnings.take(30), ...report.extended.warnings.take(30),
      '', 'Scope: static audit only. No execution, signature or runtime verification.',
    ].expand(_wrap).toList();
    final pages = <List<String>>[];
    for(var i=0;i<lines.length;i+=_linesPerPage) {
      pages.add(lines.skip(i).take(_linesPerPage).toList());
    }
    final objects=<String>[
      '<< /Type /Catalog /Pages 2 0 R >>',
      '<< /Type /Pages /Count ${pages.length} /Kids [${List.generate(pages.length,(i)=>"${4+i*2} 0 R").join(" ")}] >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    ];
    for(var i=0;i<pages.length;i++) {
      final contentId=5+i*2;
      final text=StringBuffer('BT /F1 10 Tf 14 TL 42 793 Td\n');
      text.writeln('(RevAPK - page ${i+1}/${pages.length}) Tj T* T*');
      for(final line in pages[i]) { text.writeln('(${_escape(line)}) Tj T*'); }
      text.writeln('ET');
      final content=text.toString();
      objects.add('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R >> >> /Contents $contentId 0 R >>');
      objects.add('<< /Length ${ascii.encode(content).length} >>\nstream\n${content}endstream');
    }
    final bytes=BytesBuilder();
    void append(String value)=>bytes.add(ascii.encode(value));
    append('%PDF-1.4\n');
    final offsets=<int>[0];
    for(var i=0;i<objects.length;i++) {
      offsets.add(bytes.length);
      append('${i+1} 0 obj\n${objects[i]}\nendobj\n');
    }
    final xref=bytes.length;
    append('xref\n0 ${offsets.length}\n0000000000 65535 f \n');
    for(final offset in offsets.skip(1)) {
      append('${offset.toString().padLeft(10,"0")} 00000 n \n');
    }
    append('trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
    return bytes.takeBytes();
  }

  static Iterable<String> _wrap(String value) sync* {
    final clean=String.fromCharCodes(value.codeUnits.map((c)=>c>=32&&c<=126?c:63));
    if(clean.isEmpty) {yield ''; return;}
    for(var i=0;i<clean.length;i+=_width) {
      yield clean.substring(i,i+_width>clean.length?clean.length:i+_width);
    }
  }

  static String _escape(String value)=>value.replaceAll('\\','\\\\')
      .replaceAll('(','\\(').replaceAll(')','\\)');
}
