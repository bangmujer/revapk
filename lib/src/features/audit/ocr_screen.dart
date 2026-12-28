library;
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/audit/local_ocr.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key,this.bytes});
  final Uint8List? bytes;
  @override State<OcrScreen> createState()=>_OcrScreenState();
}
class _OcrScreenState extends State<OcrScreen>{
  Uint8List? _bytes;
  bool _busy=false;
  String? _result;
  @override void initState(){super.initState();_bytes=widget.bytes;}
  Future<void> _pick()async{
    try{
      final file=await FilePicker.pickFile(type:FileType.custom,allowedExtensions:['png','jpg','jpeg']);
      if(file?.path==null)return;
      final bytes=BytesBuilder();
      await for(final chunk in File(file!.path!).openRead(0,LocalOcr.maxBytes+1)){
        bytes.add(chunk);
        if(bytes.length>LocalOcr.maxBytes)throw const FormatException('Gambar maksimum 2 MiB.');
      }
      if(mounted)setState((){_bytes=bytes.takeBytes();_result=null;});
    }catch(e){if(mounted)setState(()=>_result='Gagal: $e');}
  }
  Future<void> _run()async{
    final bytes=_bytes;if(bytes==null||_busy)return;
    setState((){_busy=true;_result=null;});
    try{final result=await LocalOcr.recognize(bytes);if(mounted)setState(()=>_result=result.isEmpty?'Tidak ada teks terbaca.':result);}
    catch(e){if(mounted)setState(()=>_result='Gagal: $e');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('OCR perangkat')),
    body:ListView(padding:const EdgeInsets.all(16),children:[
      const Text('Analisis teks pada PNG/JPEG milik sendiri, maks. 2 MiB, langsung di perangkat. Hasil dapat keliru; indikator kredensial disembunyikan sebisa mungkin. Tidak diunggah.'),
      OutlinedButton.icon(onPressed:_busy?null:_pick,icon:const Icon(Icons.image_outlined),label:const Text('Pilih gambar')),
      if(_bytes!=null)...[
        Text('${_bytes!.length} byte dipilih'),
        FilledButton.icon(onPressed:_busy?null:_run,icon:const Icon(Icons.document_scanner),label:const Text('Kenali teks')),
      ],
      if(_busy)const LinearProgressIndicator(),
      if(_result!=null)SelectableText(_result!),
    ]));
}
