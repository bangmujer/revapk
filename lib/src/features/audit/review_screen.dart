/// Explicit synchronization of manually written review notes, not APKs.
library;
import 'package:flutter/material.dart';
import '../../core/vps/vps_client.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key,required this.hash});
  final String hash;
  @override State<ReviewScreen> createState()=>_ReviewScreenState();
}
class _ReviewScreenState extends State<ReviewScreen>{
  final _url=TextEditingController(),_token=TextEditingController(),
    _author=TextEditingController(),_note=TextEditingController();
  List<Map<String,dynamic>> _notes=[];
  bool _busy=false;
  String? _status;
  VpsClient? _active;

  Future<void> _sync({bool post=false})async{
    if(_busy)return;
    final url=_url.text.trim(),token=_token.text.trim(),author=_author.text.trim(),text=_note.text.trim();
    if(post&&(author.isEmpty||author.length>60||text.isEmpty||text.length>1000)){
      setState(()=>_status='Isi nama dan catatan (maksimum 1000 karakter).');return;
    }
    if(post){
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Kirim catatan ke tim?'),
        content:const Text('Hanya hash APK, nama tampilan dan catatan dikirim ke VPS ini. Jangan masukkan rahasia atau source code. Semua pemegang token tim dapat membaca catatan tersebut.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Kirim'))]));
      if(ok!=true||!mounted)return;
    }
    setState((){_busy=true;_status=null;});
    try{
      final client=VpsClient(url,token);
      _active=client;
      if(post){
        await client.addReviewNote(widget.hash,author,text);
        if(mounted)_note.clear();
      }
      final data=await client.reviewNotes(widget.hash);
      final notes=data['notes'];
      if(notes is! List)throw const FormatException('Response review tidak valid.');
      final parsed=notes.whereType<Map<String,dynamic>>().take(100).toList();
      if(mounted)setState((){_notes=parsed;_status=post?'Catatan tersimpan.':'${parsed.length} catatan tersinkronisasi.';});
    }catch(e){if(mounted)setState(()=>_status='Gagal: $e');}
    finally{
      _active?.close();_active=null;
      if(mounted)setState(()=>_busy=false);
    }
  }
  @override void dispose(){_active?.close();_url.dispose();_token.dispose();_author.dispose();_note.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Review tim privat')),
    body:ListView(padding:const EdgeInsets.all(16),children:[
      const Text('Catatan per hash APK pada worker HTTPS yang dikonfigurasi operator. Nama penulis adalah klaim sendiri; token tidak disimpan. Tidak ada upload APK atau source.'),
      SelectableText(widget.hash),
      TextField(controller:_url,readOnly:_busy,decoration:const InputDecoration(labelText:'URL HTTPS worker')),
      TextField(controller:_token,readOnly:_busy,obscureText:true,decoration:const InputDecoration(labelText:'Token review tim')),
      OutlinedButton(onPressed:_busy?null:()=>_sync(),child:const Text('Muat catatan')),
      TextField(controller:_author,readOnly:_busy,maxLength:60,decoration:const InputDecoration(labelText:'Nama tampilan')),
      TextField(controller:_note,readOnly:_busy,maxLength:1000,maxLines:4,decoration:const InputDecoration(labelText:'Catatan review')),
      FilledButton(onPressed:_busy?null:()=>_sync(post:true),child:const Text('Kirim catatan')),
      if(_busy)const LinearProgressIndicator(),
      if(_status!=null)SelectableText(_status!),
      for(final note in _notes.reversed)Card(child:ListTile(
        title:Text(note['author']?.toString()??''),
        subtitle:SelectableText('${note['createdAt']??""}\n${note['text']??""}'))),
    ]));
}
