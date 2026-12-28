/// Hash-verified APK backups and safe local report export.
library;

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'apk_audit.dart';
import 'pdf_report.dart';
import '../utils/decoder_export.dart';

/// Always creates a new copy; never overwrites the selected original.
class ProjectFiles {
  static Future<String> _hash(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();

  /// Back up the original in a content-addressed application directory.
  static Future<String> backup(String source, String expectedHash) async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/RevAPK/backups');
    await directory.create(recursive: true);
    final destination = File('${directory.path}/$expectedHash.apk');
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash)) {
      throw const FormatException('Invalid backup hash');
    }
    if (await destination.exists() && await _hash(destination) == expectedHash) {
      return destination.path;
    }
    final staging = await directory.createTemp('copy-');
    try {
      final copied = await File(source).copy('${staging.path}/original.apk');
      if (await _hash(copied) != expectedHash) {
        throw StateError('APK berubah setelah analisis; backup dibatalkan.');
      }
      await copied.rename(destination.path);
      return destination.path;
    } finally {
      await staging.delete(recursive: true);
    }
  }

  /// Restore a verified backup as a separate APK, not over the source.
  static Future<String> restore(String expectedHash) async {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash)) {
      throw const FormatException('Invalid backup hash');
    }
    final root = await getApplicationDocumentsDirectory();
    final source = File('${root.path}/RevAPK/backups/$expectedHash.apk');
    if (!await source.exists() || await _hash(source) != expectedHash) {
      throw StateError('Backup tidak tersedia atau hash tidak cocok.');
    }
    final directory = Directory('${root.path}/RevAPK/restored');
    await directory.create(recursive: true);
    final destination = await directory.createTemp('restore-');
    try {
      final restored = await source.copy('${destination.path}/original.apk');
      if (await _hash(restored) != expectedHash) throw StateError('Restore hash mismatch');
      return restored.path;
    } catch (_) {
      await destination.delete(recursive: true);
      rethrow;
    }
  }

  /// Explicit export of user-provided decoder data; never uploaded.
  static Future<String> exportDecode(List<String> chain) async {
    final csv = DecoderExport.csv(chain);
    final text = DecoderExport.text(chain);
    final root = await getApplicationDocumentsDirectory();
    final base = Directory('${root.path}/RevAPK/reports');
    await base.create(recursive: true);
    final dir = await base.createTemp('decode-');
    try {
      await File('${dir.path}/decoded.csv').writeAsString(csv);
      await File('${dir.path}/decoded.txt').writeAsString(text);
      return dir.path;
    } catch (_) {
      await dir.delete(recursive: true);
      rethrow;
    }
  }

  /// Export a compact batch audit into a fresh local directory.
  static Future<String> exportBatch(Map<String, Object> report) async {
    final root = await getApplicationDocumentsDirectory();
    final base = Directory('${root.path}/RevAPK/reports');
    await base.create(recursive: true);
    final dir = await base.createTemp('batch-');
    final file = File('${dir.path}/batch.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(report));
    return file.path;
  }

  /// Write JSON, HTML and PDF audit reports containing escaped static facts.
  static Future<String> export(AuditReport report) async {
    final root = await getApplicationDocumentsDirectory();
    final base = Directory('${root.path}/RevAPK/reports');
    await base.create(recursive: true);
    final dir = await base.createTemp('audit-');
    final json = const JsonEncoder.withIndent('  ').convert(report.toJson());
    await File('${dir.path}/report.json').writeAsString(json);
    final escaped = const HtmlEscape().convert(json);
    await File('${dir.path}/report.html').writeAsString(
      '<!doctype html><html lang="id"><meta charset="utf-8">'
      '<title>RevAPK audit</title><style>body{font:16px system-ui;max-width:80ch;'
      'margin:2rem auto;padding:1rem}pre{white-space:pre-wrap;overflow-wrap:anywhere}</style>'
      '<h1>RevAPK — Laporan audit statis</h1><pre>$escaped</pre></html>',
    );
    await File('${dir.path}/report.pdf').writeAsBytes(PdfReport.render(report));
    return dir.path;
  }
}
