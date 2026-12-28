/// Editor for user-supplied decoded source files. Never modifies original.
library;
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/audit/local_source.dart';

class SourceEditScreen extends StatefulWidget {
  const SourceEditScreen({super.key});
  @override
  State<SourceEditScreen> createState()=>_SourceEditScreenState();
}
class _SourceEditScreenState extends State<SourceEditScreen>{
  final _text=TextEditingController(),_find=TextEditingController(),_replace=TextEditingController();
  LocalSource? _source;
  String? _status,_preview;
  bool _busy=false;
  Future<void> _open()async{
    setState(()=>_busy=true);
    try{
      final file=await FilePicker.pickFile(type:FileType.custom,allowedExtensions:['smali','xml']);
      if(file==null||file.path==null)return;
      final source=await LocalSource.open(file.path!,name:file.name);
      if(!mounted)return;
      setState((){_source=source;_text.text=source.original;_status=null;_preview=null;});
    }catch(e){if(mounted)setState(()=>_status='Gagal: $e');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  void _findNext(){
    final query=_find.text;
    if(query.isEmpty)return;
    final start=_text.selection.end.clamp(0,_text.text.length).toInt();
    var index=_text.text.indexOf(query,start);
    if(index<0)index=_text.text.indexOf(query);
    if(index>=0){
      _text.selection=TextSelection(baseOffset:index,extentOffset:index+query.length);
      setState(()=>_status='Ditemukan pada karakter ${index+1}.');
    }else{setState(()=>_status='Teks tidak ditemukan.');}
  }
  void _replaceAll(){
    if(_find.text.isEmpty)return;
    final updated=_text.text.replaceAll(_find.text,_replace.text);
    try{
      _source!.validate(updated);
      setState((){_text.text=updated;_preview=null;_status='Penggantian manual diterapkan di editor.';});
    }catch(e){setState(()=>_status='Gagal: $e');}
  }
  Future<void> _sdk()async{
    final source=_source;
    if(source==null)return;
    Map<String,String> values;
    try{values=source.sdkFields(_text.text);}catch(e){setState(()=>_status='Gagal: $e');return;}
    if(values.isEmpty){setState(()=>_status='Tidak ada atribut uses-sdk yang bisa diedit.');return;}
    final fields={for(final e in values.entries)e.key:TextEditingController(text:e.value)};
    final result=await showDialog<Map<String,String>>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('SDK manifest decoded'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final e in fields.entries)TextField(controller:e.value,keyboardType:TextInputType.number,
          decoration:InputDecoration(labelText:e.key)),
      ])),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Batal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,{for(final e in fields.entries)e.key:e.value.text.trim()}),
          child:const Text('Terapkan di editor')),
      ]));
    for(final field in fields.values){field.dispose();}
    if(result==null||!mounted)return;
    try{setState((){_text.text=source.withSdk(_text.text,result);_preview=null;_status='Periksa diff SDK sebelum simpan.';});}
    catch(e){setState(()=>_status='Gagal: $e');}
  }
  Future<void> _save()async{
    final source=_source;
    if(source==null)return;
    final edited=_text.text;
    try{
      final preview=source.preview(edited);
      setState(()=>_preview=preview);
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Simpan varian baru?'),
        content:SingleChildScrollView(child:SelectableText(preview)),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Simpan'))]));
      if(ok!=true||!mounted)return;
      setState(()=>_busy=true);
      final root=await getApplicationDocumentsDirectory();
      final path=await source.saveVariant(edited,Directory('${root.path}/RevAPK/source-variants'));
      if(mounted)setState(()=>_status='Salinan: $path');
    }catch(e){if(mounted)setState(()=>_status='Gagal: $e');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override void dispose(){_text.dispose();_find.dispose();_replace.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Editor source lokal')),
    body:ListView(padding:const EdgeInsets.all(16),children:[
      const Text('Pilih Smali atau XML teks dari proyek sendiri yang sudah didecode. Tidak membuka DEX atau AXML biner; hasil disimpan sebagai varian baru.'),
      OutlinedButton.icon(onPressed:_busy?null:_open,icon:const Icon(Icons.folder_open),label:const Text('Buka source')),
      if(_source!=null)...[
        Text(_source!.name,style:Theme.of(context).textTheme.titleMedium),
        if(_source!.isManifest)OutlinedButton(onPressed:_busy?null:_sdk,child:const Text('Edit SDK manifest')),
        TextField(controller:_find,decoration:const InputDecoration(labelText:'Cari')),
        TextField(controller:_replace,decoration:const InputDecoration(labelText:'Ganti dengan')),
        Wrap(spacing:8,children:[
          OutlinedButton(onPressed:_busy?null:_findNext,child:const Text('Cari berikutnya')),
          OutlinedButton(onPressed:_busy?null:_replaceAll,child:const Text('Ganti semua')),
        ]),
        TextField(controller:_text,readOnly:_busy,maxLines:18,
          style:const TextStyle(fontFamily:'monospace',fontSize:13),
          autocorrect:false,enableSuggestions:false,
          decoration:const InputDecoration(border:OutlineInputBorder(),labelText:'Source UTF-8'),
          onChanged:(_){if(_preview!=null)setState(()=>_preview=null);}),
        Wrap(spacing:8,children:[
          OutlinedButton(onPressed:_busy?null:(){
            try{setState(()=>_preview=_source!.preview(_text.text));}
            catch(e){setState(()=>_status='Gagal: $e');}
          },child:const Text('Preview diff')),
          FilledButton(onPressed:_busy?null:_save,child:const Text('Simpan varian')),
        ]),
        if(_preview!=null)SelectableText(_preview!,style:const TextStyle(fontFamily:'monospace')),
      ],
      if(_busy)const LinearProgressIndicator(),
      if(_status!=null)SelectableText(_status!),
    ]));
}
