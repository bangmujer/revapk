import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/apk_archive.dart';
import 'package:revapk/src/core/audit/media_export.dart';

void main(){
  test('media export checks selected entry metadata and saves only selected bytes',()async{
    final dir=await Directory.systemTemp.createTemp('revapk-media-');
    try{
      final package=Archive()..addFile(ArchiveFile('assets/demo.png',4,[1,2,3,4]))
        ..addFile(ArchiveFile('assets/secret.png',3,[9,9,9]));
      final file=await File('${dir.path}/demo.apk').writeAsBytes(ZipEncoder().encode(package));
      final archive=ApkArchive.open(file.path);
      final selected=archive.entries.firstWhere((e)=>e.name=='assets/demo.png');
      final private=archive.entries.firstWhere((e)=>e.name=='assets/secret.png');
      archive.close();
      expect(MediaExport.supports(private),isFalse);
      final bytes=MediaExport.read((file.path,selected));
      expect(bytes,[1,2,3,4]);
      final output=await MediaExport.save(dir,selected,bytes);
      expect(await File(output).readAsBytes(),bytes);
      final wrong=AuditEntry(selected.name,selected.size,selected.compressedSize,
        selected.crc+1,selected.method,selected.offset,selected.flags);
      expect(()=>MediaExport.read((file.path,wrong)),throwsFormatException);
    }finally{await dir.delete(recursive:true);}
  });
}
