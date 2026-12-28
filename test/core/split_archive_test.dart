import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/split_archive.dart';
import 'audit_fixtures.dart';

void main() {
  test('split archive inventory and bounded export preserve the APK bytes', () async {
    final dir = await Directory.systemTemp.createTemp('revapk-split-');
    try {
      final apk = base64Decode(apkFixture);
      final archive = Archive()
        ..addFile(ArchiveFile('base.apk', apk.length, apk))
        ..addFile(ArchiveFile('splits/config.id.apk', apk.length, apk))
        ..addFile(ArchiveFile('manifest.json', 2, [123, 125]));
      final source = await File('${dir.path}/demo.xapk').writeAsBytes(ZipEncoder().encode(archive));
      final info = await SplitArchive.inspect(source.path);
      expect(info.parts.length, 2);
      expect(info.canExport, isTrue);
      final output = await SplitArchive.export((source.path, info.sourceSha256, dir.path));
      expect(await File('$output/part-00.apk').readAsBytes(), apk);
      final report = jsonDecode(await File('$output/apk-set.json').readAsString()) as Map;
      expect(report['signatureVerified'], isFalse);
      expect(report['merged'], isFalse);
      await expectLater(SplitArchive.export((source.path, 'wrong', dir.path)), throwsFormatException);
    } finally {
      await dir.delete(recursive: true);
    }
  });

  test('invalid nested APK rejects and cleans up staged directory', () async {
    final dir = await Directory.systemTemp.createTemp('revapk-split-invalid-');
    try {
      final archive = Archive()..addFile(ArchiveFile('base.apk', 3, [1, 2, 3]));
      final source = await File('${dir.path}/bad.apks').writeAsBytes(ZipEncoder().encode(archive));
      final info = await SplitArchive.inspect(source.path);
      await expectLater(SplitArchive.export((source.path, info.sourceSha256, dir.path)), throwsFormatException);
      expect(await dir.list().map((f) => f.path).toList(), [source.path]);
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
