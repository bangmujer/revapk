/// Local command-line companion. Shared static engine, no APK execution.
library;

import 'dart:convert';
import 'dart:io';
import '../lib/src/core/audit/apk_audit.dart';

const _usage = '''
RevAPK audit companion
  dart run tool/revapk.dart scan <file.apk>
  dart run tool/revapk.dart diff <before.apk> <after.apk>
  dart run tool/revapk.dart dashboard <output.html> <file.apk> [file2.apk ...]
Scan and diff print JSON. Dashboard creates an offline HTML review file.
''';

Future<void> main(List<String> args) async {
  const encoder = JsonEncoder.withIndent('  ');
  try {
    if (args.length == 2 && args.first == 'scan') {
      stdout.writeln(encoder.convert((await ApkAudit.scan(args[1])).toJson()));
    } else if (args.length == 3 && args.first == 'diff') {
      final result = ApkDiff.compareFiles((args[1], args[2]));
      stdout.writeln(encoder.convert({
        'added': result.added, 'removed': result.removed, 'changed': result.changed,
        'comparison': 'ZIP CRC and size; not a signature check',
      }));
    } else if (args.length >= 3 && args.first == 'dashboard') {
      final destination = File(args[1]);
      if (!args[1].toLowerCase().endsWith('.html') || await destination.exists()) {
        throw ArgumentError('Output must be a new .html file');
      }
      const esc = HtmlEscape();
      final cards = <String>[];
      for (final path in args.skip(2)) {
        final report = await ApkAudit.scan(path);
        final file = esc.convert(report.fileName);
        final json = esc.convert(encoder.convert(report.toJson()));
        final layers = report.layers.map((layer) => '<li>${esc.convert(layer.name)}: '
            '${layer.score}/100 — ${esc.convert(layer.status)}</li>').join();
        cards.add('<article><h2>$file</h2><p>Konfigurasi: ${report.riskScore}/100</p>'
            '<ul>$layers</ul><details><summary>Metadata &amp; bukti</summary>'
            '<pre>$json</pre></details></article>');
      }
      await destination.writeAsString('<!doctype html><html lang="id"><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width"><title>RevAPK Audit</title>'
        '<style>body{background:#101923;color:#eef4f6;font:16px system-ui;margin:2rem auto;'
        'padding:1rem;max-width:1000px}article{background:#1c2936;padding:1.2rem;margin:1rem 0;'
        'border-radius:12px}h1,h2{color:#65dfc5}pre{white-space:pre-wrap;overflow-wrap:anywhere}</style>'
        '<h1>RevAPK — Audit dashboard</h1><p>Analisis statis lokal; bukan validasi proteksi runtime.</p>'
        '${cards.join()}</html>');
      stdout.writeln(destination.path);
    } else {
      stderr.writeln(_usage);
      exitCode = args.isEmpty || args.contains('--help') ? 0 : 64;
    }
  } catch (error) {
    stderr.writeln('RevAPK: $error');
    exitCode = 1;
  }
}
