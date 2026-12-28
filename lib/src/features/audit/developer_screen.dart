/// Select one DEX of a user-owned debuggable APK, edit one source, assemble a new variant.
library;
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/engine/developer_engine.dart';
import '../../core/audit/local_source.dart';

class DeveloperScreen extends StatefulWidget {
  const DeveloperScreen({super.key,required this.path,required this.sha256,required this.dexEntries});
  final String path,sha256;
  final List<String> dexEntries;
  @override State<DeveloperScreen> createState()=>_DeveloperScreenState();
}
class _DeveloperScreenState extends State<DeveloperScreen>{
  final _sourceText=TextEditingController();
  String? _dex,_id,_source,_sourceHash,_original,_status,_variant,_apk;
  String _filter='';
  bool _busy=false,_signed=false;
  List<String> _files=[];
  List<Map<String,dynamic>> _projects=[];
  @override void initState(){super.initState();_dex=widget.dexEntries.firstOrNull;_refresh();}
  Future<void> _refresh()async{
    try{final rows=await DeveloperEngine.list();if(mounted)setState(()=>_projects=rows);}
    catch(e){if(mounted)setState(()=>_status='Gagal: $e');}
  }
  Future<void> _run(Future<void> Function() task)async{
    if(_busy)return;
    setState((){_busy=true;_status=null;});
    try{await task();}
    catch(e){if(mounted)setState(()=>_status='Gagal: $e');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<bool> _confirm(String title,String body)async=>await showDialog<bool>(
    context:context,builder:(ctx)=>AlertDialog(title:Text(title),content:Text(body),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Lanjut'))]))??false;
  void _load(Map<String,dynamic> result){
    if(!mounted)return;
    setState((){
      _id=result['id'] as String;
      _files=List<String>.from(result['files'] as List);
      _source=null;_sourceHash=null;_original=null;_sourceText.clear();
      _filter='';_apk=null;_variant=null;_signed=false;
      _status='${_files.length} file Smali • API ${result['api']}';
    });
  }
  Future<void> _create()async{
    if(_dex==null)return;
    if(!await _confirm('Disassemble DEX lokal?','Hanya APK debug milik sendiri. APK asli disalin dan hash diperiksa; kode tidak dijalankan.'))return;
    if(!mounted)return;
    await _run(()async{_load(await DeveloperEngine.prepare(widget.path,widget.sha256,_dex!));await _refresh();});
  }
  Future<void> _open(String file)async{
    await _run(()async{
      final result=await DeveloperEngine.read(_id!,file);
      if(mounted)setState((){_source=file;_sourceHash=result['sha256'] as String;_original=result['text'] as String;_sourceText.text=_original!;});
    });
  }
  Future<void> _rebuild()async{
    if(_id==null||_source==null||_original==null||_sourceHash==null)return;
    final edited=_sourceText.text;
    if(edited==_original){setState(()=>_status='Ubah source secara manual sebelum membangun varian.');return;}
    String preview;
    try{preview=LocalSource('',_source!.split('/').last,_original!,_sourceHash!).preview(edited);}
    catch(e){setState(()=>_status='Gagal: $e');return;}
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Bangun varian DEX?'),
      content:SingleChildScrollView(child:SelectableText(preview)),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Assemble & repack'))]));
    if(ok!=true||!mounted)return;
    await _run(()async{
      final result=await DeveloperEngine.rebuild(_id!,_source!,_sourceHash!,edited);
      if(mounted)setState((){
        _variant=result['variant'] as String;_apk=result['apk'] as String;_signed=false;
        _status='Varian unsigned (belum siap instal): $_apk\nDEX: ${result['dex']}\nSHA-256: ${result['sha256']}';
      });
    });
  }
  Future<void> _sign()async{
    if(_id==null||_variant==null||_busy)return;
    final file=await FilePicker.pickFile(type:FileType.custom,allowedExtensions:['p12','pfx']);
    if(file?.path==null||!mounted)return;
    final alias=TextEditingController(),password=TextEditingController();
    final values=await showDialog<List<String>>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Tanda tangani dengan key sendiri'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('PKCS#12 lokal. Password hanya dipakai pada operasi ini. Sertifikat baru tidak menggantikan identitas publisher asli.'),
        TextField(controller:alias,decoration:const InputDecoration(labelText:'Alias')),
        TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password')),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Batal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,[alias.text.trim(),password.text]),child:const Text('Sign & verify'))]));
    alias.dispose();password.dispose();
    if(values==null||!mounted)return;
    await _run(()async{
      try{
        final result=await DeveloperEngine.sign(_id!,_variant!,file!.path!,values[0],values[1]);
        if(mounted)setState((){
          _apk=result['apk'] as String;_signed=true;
          _status='Signature terverifikasi • v1 ${result['v1']} • v2 ${result['v2']} • v3 ${result['v3']}\n$_apk\nSHA-256: ${result['sha256']}';
        });
      }finally{values[1]='';}
    });
  }
  Future<void> _export()async{
    final path=_apk;if(path==null)return;
    await _run(()async{
      final file=File(path);
      if(await file.length()>32*1024*1024)throw const FormatException('Ekspor picker maksimum 32 MiB; salinan tersimpan di workspace.');
      final result=await FilePicker.saveFile(dialogTitle:'Simpan salinan APK',fileName:_signed?'revapk-signed.apk':'revapk-unsigned.apk',bytes:await file.readAsBytes());
      if(mounted)setState(()=>_status=result==null?'Ekspor dibatalkan.':'Salinan diekspor: $result');
    });
  }
  @override void dispose(){_sourceText.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final filtered=_files.where((f)=>f.toLowerCase().contains(_filter.toLowerCase())).take(40);
    return Scaffold(appBar:AppBar(title:const Text('Workspace DEX developer')),
      body:ListView(padding:const EdgeInsets.all(16),children:[
        const Text('Android-only • APK debuggable milik sendiri. Disassemble satu DEX, edit satu file Smali, assemble dan repack; resource dan manifest biner tetap sama. Tidak menjalankan atau memasang APK.'),
        if(widget.dexEntries.isNotEmpty)
          DropdownButton<String>(value:_dex,isExpanded:true,items:widget.dexEntries.map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),
            onChanged:_busy?null:(value)=>setState(()=>_dex=value)),
        FilledButton(onPressed:_busy||_dex==null?null:_create,child:const Text('Buat workspace dari DEX')),
        for(final pr in _projects)ListTile(
          title:Text('${pr['dex']??"Workspace"}'),
          subtitle:Text(pr['id'].toString(),maxLines:1),
          onTap:_busy||pr['sha256']!=widget.sha256?null:()=>_run(()async=>_load(await DeveloperEngine.resume(pr['id'] as String,widget.sha256))),
          trailing:IconButton(tooltip:'Hapus workspace dan semua variannya',icon:const Icon(Icons.delete_outline),
            onPressed:_busy?null:()async{
              if(!await _confirm('Hapus workspace?','Salinan source dan varian internal akan dihapus. APK asli tidak disentuh.'))return;
              if(!mounted)return;
              await _run(()async{
                await DeveloperEngine.remove(pr['id'] as String);
                if(mounted&&_id==pr['id'])setState((){_id=null;_source=null;_files=[];_apk=null;_variant=null;});
                await _refresh();
              });
            })),
        if(_id!=null)...[
          TextField(onChanged:(v)=>setState(()=>_filter=v),decoration:const InputDecoration(labelText:'Cari file Smali')),
          Text('${_files.length} file • 40 hasil pertama'),
          for(final file in filtered)ListTile(dense:true,title:Text(file),onTap:_busy?null:()=>_open(file)),
          if(_source!=null)...[
            SelectableText(_source!),
            TextField(controller:_sourceText,readOnly:_busy,maxLines:20,autocorrect:false,enableSuggestions:false,
              style:const TextStyle(fontFamily:'monospace',fontSize:13),decoration:const InputDecoration(border:OutlineInputBorder(),labelText:'Smali source')),
            FilledButton(onPressed:_busy?null:_rebuild,child:const Text('Preview & rebuild varian')),
          ],
          if(_variant!=null)...[
            OutlinedButton(onPressed:_busy||_signed?null:_sign,child:const Text('Sign & verify PKCS#12')),
            OutlinedButton(onPressed:_busy?null:_export,child:const Text('Ekspor salinan APK')),
          ],
        ],
        if(_busy)const LinearProgressIndicator(),
        if(_status!=null)SelectableText(_status!),
      ]));
  }
}
