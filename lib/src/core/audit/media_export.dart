/// Explicit export of one selected media entry, not arbitrary ZIP extraction.
library;
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'apk_archive.dart';

class MediaExport {
  static const maxBytes=8*1024*1024;
  static final _extensions=RegExp(r'\.(png|jpe?g|webp|gif|wav|ogg|mp3|m4a|mp4|webm)$',caseSensitive:false);
  static final _private=RegExp(r'(credential|private[_-]?key|secret|password|keystore|\.env)(?:[./_-]|$)',caseSensitive:false);
  static bool supports(AuditEntry entry)=> !entry.isDirectory&&entry.size>0&&entry.size<=maxBytes&&
    (entry.name.startsWith('assets/')||entry.name.startsWith('res/raw/')||
      entry.name.startsWith('res/drawable')||entry.name.startsWith('res/mipmap'))&&
    _extensions.hasMatch(entry.name)&&!_private.hasMatch(entry.name);

  static Uint8List read((String,AuditEntry) request){
    final (path,selected)=request;
    if(!supports(selected))throw const FormatException('Entri media tidak didukung.');
    final zip=ApkArchive.open(path);
    try{
      final matches=zip.entries.where((entry)=>entry.name==selected.name).toList();
      if(matches.length!=1||matches.single.crc!=selected.crc||matches.single.size!=selected.size||
          !supports(matches.single))throw const FormatException('Entri berubah; audit ulang.');
      return zip.read(matches.single,limit:maxBytes);
    }finally{zip.close();}
  }

  static Future<String> save(Directory parent,AuditEntry entry,Uint8List bytes)async{
    if(!supports(entry)||bytes.length!=entry.size)throw const FormatException('Media tidak valid.');
    await parent.create(recursive:true);
    final dir=await parent.createTemp('media-');
    try{
      final extension=_extensions.firstMatch(entry.name)![1]!.toLowerCase();
      final file=File('${dir.path}/selected.$extension');
      await file.writeAsBytes(bytes,flush:true);
      await File('${dir.path}/media.json').writeAsString(jsonEncode({
        'entry':entry.name,'size':bytes.length,'sha256':sha256.convert(bytes).toString(),
        'warning':'Extension only; media format is not authenticated.',
      }));
      return file.path;
    }catch(_){await dir.delete(recursive:true);rethrow;}
  }
}
