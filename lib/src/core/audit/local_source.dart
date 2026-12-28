/// Edit a user-selected decoded text file, not compiled Android binary XML/DEX.
library;
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

class LocalSource {
  const LocalSource(this.path,this.name,this.original,this.hash);
  final String path,name,original,hash;
  static const maxBytes=256*1024;
  static const androidNs='http://schemas.android.com/apk/res/android';
  bool get isXml=>name.toLowerCase().endsWith('.xml');
  bool get isManifest=>name=='AndroidManifest.xml';

  static Future<List<int>> _read(File file) async {
    final bytes=<int>[];
    await for(final chunk in file.openRead(0,maxBytes+1)) {
      bytes.addAll(chunk);
      if(bytes.length>maxBytes) throw const FormatException('File maksimum 256 KiB.');
    }
    return bytes;
  }

  static Future<LocalSource> open(String path,{required String name}) async {
    if(!RegExp(r'^[A-Za-z0-9_.$-]{1,160}\.(smali|xml)$',caseSensitive:false).hasMatch(name)) {
      throw const FormatException('Pilih Smali atau XML hasil decode.');
    }
    final bytes=await _read(File(path));
    final text=utf8.decode(bytes);
    if(text.contains('\u0000')) throw const FormatException('File harus teks UTF-8.');
    final source=LocalSource(path,name,text,sha256.convert(bytes).toString());
    source.validate(text);
    return source;
  }

  void validate(String text) {
    if(utf8.encode(text).length>maxBytes || text.contains('\u0000') || text.trim().isEmpty) {
      throw const FormatException('Teks kosong, biner, atau terlalu panjang.');
    }
    if(isXml) {
      if(RegExp(r'<!\s*(DOCTYPE|ENTITY)',caseSensitive:false).hasMatch(text)) {
        throw const FormatException('DTD/entity tidak didukung.');
      }
      final xml=XmlDocument.parse(text);
      if(isManifest && xml.rootElement.name.local!='manifest') {
        throw const FormatException('Root manifest tidak valid.');
      }
    } else if(!RegExp(r'^\s*\.class\s+',multiLine:true).hasMatch(text)) {
      throw const FormatException('Deklarasi class Smali tidak ditemukan.');
    }
  }

  /// Numeric SDK fields in an already decoded manifest, no binary XML rewriting.
  Map<String,String> sdkFields(String text) {
    if(!isManifest) return {};
    validate(text);
    final items=XmlDocument.parse(text).rootElement.findElements('uses-sdk').toList();
    if(items.length!=1) return {};
    final sdk=items.single;
    return { for(final field in ['minSdkVersion','targetSdkVersion','maxSdkVersion'])
      if(sdk.getAttribute(field,namespaceUri:androidNs)!=null)
        field:sdk.getAttribute(field,namespaceUri:androidNs)! };
  }

  String withSdk(String text,Map<String,String> values) {
    if(!isManifest || values.isEmpty) throw const FormatException('Manifest decoded diperlukan.');
    final existing=sdkFields(text);
    final doc=XmlDocument.parse(text);
    final sdk=doc.rootElement.findElements('uses-sdk').single;
    for(final entry in values.entries) {
      if(!existing.containsKey(entry.key) || !RegExp(r'^\d{1,3}$').hasMatch(entry.value) ||
          int.parse(entry.value)<1 || int.parse(entry.value)>999) {
        throw const FormatException('Hanya atribut SDK numerik yang sudah tersedia.');
      }
      sdk.getAttributeNode(entry.key,namespaceUri:androidNs)!.value=entry.value;
    }
    final numbers={...existing,...values};
    final min=int.tryParse(numbers['minSdkVersion']??'');
    final target=int.tryParse(numbers['targetSdkVersion']??'');
    final max=int.tryParse(numbers['maxSdkVersion']??'');
    if ((min!=null&&target!=null&&min>target)||(max!=null&&min!=null&&max<min)||(max!=null&&target!=null&&max<target)) {
      throw const FormatException('Urutan min/target/max SDK tidak valid.');
    }
    final result=doc.toXmlString();
    validate(result);
    return result;
  }

  /// A bounded preview: one contiguous changed range, not a multi-hunk diff.
  String preview(String edited) {
    validate(edited);
    final a=original.split('\n'),b=edited.split('\n');
    var start=0,end=0;
    while(start<a.length&&start<b.length&&a[start]==b[start]){start++;}
    if(start==a.length&&start==b.length)return 'Tidak ada perubahan.';
    while(end<a.length-start&&end<b.length-start&&a[a.length-1-end]==b[b.length-1-end]){end++;}
    final old=a.sublist(start,a.length-end),next=b.sublist(start,b.length-end);
    return 'Baris awal: ${start+1} • lama ${old.length}, baru ${next.length}\n'
      '${old.take(80).map((line)=>"- ${line.length>300?line.substring(0,300):line}").join("\n")}\n'
      '${next.take(80).map((line)=>"+ ${line.length>300?line.substring(0,300):line}").join("\n")}\n'
      '${old.length>80||next.length>80?"[Preview dipotong]":""}';
  }

  Future<String> saveVariant(String edited,Directory parent) async {
    validate(edited);
    if(edited==original)throw const FormatException('Tidak ada perubahan.');
    if(sha256.convert(await _read(File(path))).toString()!=hash){
      throw const FormatException('File asli berubah; buka ulang.');
    }
    await parent.create(recursive:true);
    final dir=await parent.createTemp('source-');
    try{
      final output=File(p.join(dir.path,name));
      await output.writeAsString(edited,flush:true);
      await File(p.join(dir.path,'original.txt')).writeAsString(original,flush:true);
      await File(p.join(dir.path,'variant.json')).writeAsString(jsonEncode({
        'version':1,'name':name,'originalSha256':hash,
        'editedSha256':sha256.convert(utf8.encode(edited)).toString(),
      }));
      return output.path;
    }catch(_){await dir.delete(recursive:true);rethrow;}
  }
}
