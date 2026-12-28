/// Native Android developer-only workspace interface.
library;
import 'package:flutter/services.dart';

class DeveloperEngine {
  static const _channel=MethodChannel('revapk/engine');
  static Future<Map<String,dynamic>> _map(String method,Map<String,String> args)async{
    final value=await _channel.invokeMapMethod<String,dynamic>(method,args);
    if(value==null)throw StateError('Native workspace response missing.');
    return value;
  }
  static Future<List<Map<String,dynamic>>> list()async{
    final rows=await _channel.invokeListMethod<dynamic>('developerList')??[];
    return rows.map((row)=>Map<String,dynamic>.from(row as Map)).toList();
  }
  static Future<Map<String,dynamic>> prepare(String path,String sha256,String dex)=>
    _map('developerPrepare',{'path':path,'sha256':sha256,'dex':dex});
  static Future<Map<String,dynamic>> resume(String id,String sha256)=>_map('developerResume',{'id':id,'sha256':sha256});
  static Future<Map<String,dynamic>> read(String id,String source)=>_map('developerRead',{'id':id,'source':source});
  static Future<Map<String,dynamic>> rebuild(String id,String source,String sha256,String text)=>
    _map('developerRebuild',{'id':id,'source':source,'sha256':sha256,'text':text});
  static Future<Map<String,dynamic>> sign(String id,String variant,String keyPath,String alias,String password)=>
    _map('developerSign',{'id':id,'variant':variant,'keyPath':keyPath,'alias':alias,'password':password});
  static Future<void> remove(String id)async{
    if(await _channel.invokeMethod<bool>('developerRemove',{'id':id})!=true)throw StateError('Workspace removal failed.');
  }
}
