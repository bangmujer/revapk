import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/local_source.dart';

void main(){
  test('manifest SDK changes preserve original and create separate hash-checked file',()async{
    final dir=await Directory.systemTemp.createTemp('revapk-source-');
    try{
      const source='<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="test.owned"><uses-sdk android:minSdkVersion="23" android:targetSdkVersion="34"/><application android:label="Test"/></manifest>';
      final file=await File('${dir.path}/AndroidManifest.xml').writeAsString(source);
      final edit=await LocalSource.open(file.path,name:'AndroidManifest.xml');
      expect(edit.sdkFields(edit.original)['minSdkVersion'],'23');
      final result=edit.withSdk(edit.original,{'minSdkVersion':'26'});
      expect(result,contains('minSdkVersion="26"'));
      expect(result,contains('android:label="Test"'));
      expect(()=>edit.withSdk(edit.original,{'minSdkVersion':'40'}),throwsFormatException);
      expect(edit.preview(result),contains('26'));
      final saved=await edit.saveVariant(result,dir);
      expect(await File(saved).readAsString(),result);
      expect(await file.readAsString(),source);
      await file.writeAsString('$source\n');
      await expectLater(edit.saveVariant(result,dir),throwsFormatException);
    }finally{await dir.delete(recursive:true);}
  });
  test('reject binary XML and DTD on selected source',()async{
    final dir=await Directory.systemTemp.createTemp('revapk-source-');
    try{
      final file=await File('${dir.path}/bad.xml').writeAsBytes([0,1,2]);
      await expectLater(LocalSource.open(file.path,name:'bad.xml'),throwsFormatException);
      await file.writeAsString('<!DOCTYPE root><root/>');
      await expectLater(LocalSource.open(file.path,name:'bad.xml'),throwsFormatException);
    }finally{await dir.delete(recursive:true);}
  });
}
