import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/apk_archive.dart';
import 'package:revapk/src/core/audit/asset_preview.dart';
import 'audit_fixtures.dart';

void main() {
  test('selected JS fixture is previewed without extracting or executing', () async {
    final dir=await Directory.systemTemp.createTemp('revapk-preview-');
    try {
      final file=await File('${dir.path}/sample.apk').writeAsBytes(base64Decode(apkFixture));
      final zip=ApkArchive.open(file.path);
      final entry=zip.entries.singleWhere((e)=>e.name=='assets/demo.js');
      zip.close();
      final result=AssetPreview.read((file.path,entry));
      expect(result.text,contains('console.log'));
      expect(result.redactedLines,0);
      expect(dir.listSync().length,1);
      final wrong=AuditEntry(entry.name,entry.size,entry.compressedSize,entry.crc+1,entry.method,entry.offset,entry.flags);
      expect(()=>AssetPreview.read((file.path,wrong)),throwsFormatException);
    }finally{await dir.delete(recursive:true);}
  });
  test('known credential indicators are hidden before display', () {
    final (text,count)=AssetPreview.redact('hello\napi_key = "sample-secret"\nworld');
    expect(count,1);
    expect(text,isNot(contains('sample-secret')));
    expect(text,contains('world'));
    final (pem,_)=AssetPreview.redact('-----BEGIN PRIVATE KEY-----\nfixture\n-----END PRIVATE KEY-----');
    expect(pem,isNot(contains('fixture')));
  });
}
