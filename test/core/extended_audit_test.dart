/// Tests real index parsing, redaction, PDF layout syntax and local decoders.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/apk_audit.dart';
import 'package:revapk/src/core/audit/dex_structure.dart';
import 'package:revapk/src/core/audit/extended_audit.dart';
import 'package:revapk/src/core/audit/pdf_report.dart';
import 'package:revapk/src/core/utils/decode_utils.dart';
import 'package:revapk/src/core/utils/proto_inspector.dart';
import 'package:revapk/src/core/vps/vps_client.dart';
import 'audit_fixtures.dart';

Uint8List dexFixture() {
  const names=['Lcom/example/Fixture;','Ljavax/crypto/Cipher;','run','getInstance'];
  final content=<int>[];
  final offsets=<int>[];
  for(final name in names) {
    offsets.add(184+content.length);
    content.addAll([name.length,...ascii.encode(name),0]);
  }
  final data=Uint8List(184+content.length);
  final d=ByteData.sublistView(data);
  data.setRange(0,8,ascii.encode('dex\n035\u0000'));
  d.setUint32(32,data.length,Endian.little);
  d.setUint32(36,112,Endian.little);
  d.setUint32(40,0x12345678,Endian.little);
  for(final entry in {56:4,60:112,64:2,68:128,88:2,92:136,96:1,100:152}.entries) {
    d.setUint32(entry.key,entry.value,Endian.little);
  }
  for(var i=0;i<offsets.length;i++) d.setUint32(112+i*4,offsets[i],Endian.little);
  d.setUint32(128,0,Endian.little);d.setUint32(132,1,Endian.little);
  d.setUint16(136,0,Endian.little);d.setUint32(140,2,Endian.little);
  d.setUint16(144,1,Endian.little);d.setUint32(148,3,Endian.little);
  d.setUint32(152,0,Endian.little);
  data.setRange(184,data.length,content);
  return data;
}

void main() {
  test('DEX class table and actual public API reference types',(){
    final parsed=DexStructureReader.read(dexFixture());
    expect(parsed.classes,['Lcom/example/Fixture;']);
    expect(parsed.methodRefs['Lcom/example/Fixture;'],['run']);
    expect(parsed.categories['Crypto'],1);
    final corrupt=dexFixture();
    ByteData.sublistView(corrupt).setUint32(60,999999,Endian.little);
    expect(()=>DexStructureReader.read(corrupt),throwsFormatException);
  });
  test('ELF and redacted credential counts',(){
    final elf=Uint8List(64);
    elf.setRange(0,6,[0x7f,69,76,70,2,1]);
    ByteData.sublistView(elf).setUint16(18,183,Endian.little);
    expect(ExtendedAuditReader.elfHeader(elf)?['machine'],'AArch64');
    const fake='fictional-test-only-value';
    final counts=ExtendedAuditReader.redactedIndicators('password="$fake"');
    expect(counts['Credential assignment marker'],1);
    expect(jsonEncode(counts),isNot(contains(fake)));
  });
  test('local decoder formats and bounded gzip',(){
    expect(decodeBase32('MZXW6==='),'foo');
    expect(decodeEntities('a&amp;b &#65;'),'a&b A');
    expect(decodeQuotedPrintable('hello=20world'),'hello world');
    expect(decodeGzipBase64(base64.encode(gzip.encode(utf8.encode('fixture')))),'fixture');
    expect(decodeGzipBase64(base64.encode(gzip.encode(List.filled(70000,65)))),isNull);
    expect(decodeJwt('eyJhbGciOiJub25lIn0.eyJ0ZXN0IjoxfQ.'),contains('signatureVerified'));
    expect(decodeHex('abc'),isNull);
  });
  test('protobuf wire structural fields',(){
    final parsed=ProtoInspector.inspect(Uint8List.fromList([8,1,18,3,97,98,99]));
    expect(parsed.map((e)=>[e.number,e.wireType,e.length]).toList(),[[1,0,1],[2,2,3]]);
    expect(()=>ProtoInspector.inspect(Uint8List.fromList([18,5,1])),throwsFormatException);
  });
  test('PDF header and xref offset',()async{
    final dir=Directory.systemTemp.createTempSync('revapk-pdf-');
    try{
      final file=File('${dir.path}/test.apk')..writeAsBytesSync(base64.decode(apkFixture));
      final result=await ApkAudit.scan(file.path);
      final pdf=ascii.decode(PdfReport.render(result));
      expect(pdf,startsWith('%PDF-1.4'));
      final pos=int.parse(RegExp(r'startxref\n(\d+)').firstMatch(pdf)![1]!);
      expect(pdf.substring(pos),startsWith('xref'));
      expect(pdf,contains('Static audit report'));
    }finally{dir.deleteSync(recursive:true);}
  });
  test('VPS endpoint must be HTTPS with no credentials/query',(){
    expect(VpsClient.validateBaseUrl('https://example.test/revapk').host,'example.test');
    expect(()=>VpsClient.validateBaseUrl('http://example.test'),throwsFormatException);
    expect(()=>VpsClient.validateBaseUrl('https://a:b@example.test'),throwsFormatException);
  });
}
