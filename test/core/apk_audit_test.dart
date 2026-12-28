/// Tests bounded parsing, static markers, compatibility and archive diffs.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/apk_archive.dart';
import 'package:revapk/src/core/audit/apk_audit.dart';
import 'package:revapk/src/core/audit/manifest_reader.dart';
import 'package:revapk/src/core/audit/log_diagnostics.dart';
import 'audit_fixtures.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('revapk-test-'));
  tearDown(() => dir.deleteSync(recursive: true));
  String fixture(String name, String encoded) =>
      File('${dir.path}/$name').writeAsBytesSyncAndReturn(base64.decode(encoded));

  test('compiled manifest facts and typed values', () {
    final result = ManifestReader.read(base64.decode(manifestFixture));
    expect(result.packageName, 'com.example.fixture');
    expect(result.minSdk, 24);
    expect(result.targetSdk, 34);
    expect(result.debuggable, isTrue);
    expect(result.permissions, ['android.permission.INTERNET']);
    expect(result.components, ['activity: .MainActivity']);
  });

  test('invalid or truncated AXML fails explicitly', () {
    expect(() => ManifestReader.read(Uint8List(5)), throwsFormatException);
    final bytes = base64.decode(manifestFixture);
    expect(() => ManifestReader.read(Uint8List.sublistView(bytes, 0, 70)),
        throwsFormatException);
  });

  test('audit genuine ZIP contents and six layer statuses', () async {
    final path = fixture('sample.apk', apkFixture);
    final report = await ApkAudit.scan(path);
    expect(report.entries.length, 4);
    expect(report.manifest?.minSdk, 24);
    expect(report.frameworks, ['Flutter']);
    expect(report.abis, ['arm64-v8a']);
    expect(report.dex['classes.dex']?['methods'], 4);
    expect(report.jsFiles, ['assets/demo.js']);
    expect(report.layers.length, 6);
    expect(report.layers[0].score, 0);
    expect(report.layers[3].score, 60);
    expect(report.layers[5].score, 60);
    expect(report.riskScore, 25);
    expect(report.compatibility(23, 'x86').join(' '), contains('di bawah minSdk'));
    expect(report.compatibility(23, 'x86').join(' '), contains('ABI x86'));
    expect(report.warnings, isEmpty);
    expect(jsonEncode(report.toJson()), contains('Static indicators only'));
  });

  test('diff names and changed CRC without extraction', () {
    final a = fixture('before.apk', apkFixture);
    final b = fixture('after.apk', changedFixture);
    final diff = ApkDiff.compareFiles((a, b));
    expect(diff.added, ['assets/other.txt']);
    expect(diff.removed, ['assets/demo.js']);
    expect(diff.changed, ['lib/arm64-v8a/libflutter.so']);
  });

  test('unsafe paths and read budget are rejected', () {
    final path = fixture('traversal.apk', traversalFixture);
    expect(() => ApkArchive.open(path), throwsFormatException);
    final zip = ApkArchive.open(fixture('valid.apk', apkFixture));
    try {
      expect(() => zip.read(zip.entries.first, limit: 5), throwsFormatException);
    } finally {
      zip.close();
    }
  });

  test('log timeline counts only first minute and stores no raw message', () {
    final events = LogDiagnostics.read(
      '12-05 12:00:00.000 I ActivityTaskManager: synthetic launch\n'
      '12-05 12:00:03.000 E AndroidRuntime: FATAL EXCEPTION test\n'
      '12-05 12:01:00.000 E AndroidRuntime: FATAL EXCEPTION test',
    );
    expect(events.length, 3);
    expect(LogDiagnostics.firstMinute(events), {'Lifecycle': 1, 'Crash': 1});
    expect(events[1].line, 2);
  });
}

extension on File {
  String writeAsBytesSyncAndReturn(List<int> bytes) {
    writeAsBytesSync(bytes);
    return path;
  }
}
