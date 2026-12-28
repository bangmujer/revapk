import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/batch_audit.dart';
import 'audit_fixtures.dart';

void main() {
  test('batch summary succeeds for valid APK and contains failure for invalid input', () async {
    final temp = await Directory.systemTemp.createTemp('revapk-batch-');
    try {
      final good = await File('${temp.path}/valid.apk').writeAsBytes(base64Decode(apkFixture));
      final bad = await File('${temp.path}/invalid.apk').writeAsString('not a zip');
      final results = [await BatchAudit.scanOne(good.path), await BatchAudit.scanOne(bad.path)];
      expect(results[0].ok, isTrue);
      expect(results[0].entryCount, 4);
      expect(results[1].ok, isFalse);
      final report = BatchAudit.report(results);
      expect(report['total'], 2);
      expect(report['completed'], 1);
      expect(report['failed'], 1);
      expect(jsonEncode(report), isNot(contains(temp.path)));
    } finally {
      await temp.delete(recursive: true);
    }
  });
}
