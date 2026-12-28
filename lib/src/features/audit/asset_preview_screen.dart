/// View one explicitly selected archive asset as inert local text or PNG.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/audit/apk_archive.dart';
import '../../core/audit/asset_preview.dart';
import '../../core/audit/local_ocr.dart';
import 'ocr_screen.dart';

class AssetPreviewScreen extends StatefulWidget {
  const AssetPreviewScreen({super.key, required this.path, required this.entry});
  final String path;
  final AuditEntry entry;

  @override
  State<AssetPreviewScreen> createState()=>_AssetPreviewScreenState();
}

class _AssetPreviewScreenState extends State<AssetPreviewScreen> {
  late final Future<AssetPreview> _preview;
  String _query='';
  bool _lineNumbers=true;

  @override
  void initState() {
    super.initState();
    _preview=compute(AssetPreview.read,(widget.path,widget.entry));
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Preview aset lokal')),
    body:FutureBuilder<AssetPreview>(future:_preview,builder:(context,snapshot) {
      if(snapshot.hasError) {
        return Center(child:Padding(padding:const EdgeInsets.all(20),
          child:SelectableText('Preview tidak tersedia: ${snapshot.error}')));
      }
      final result=snapshot.data;
      if(result==null) return const Center(child:CircularProgressIndicator());
      final lines=result.text?.split('\n')??const <String>[];
      final matches=<int>[
        for(var i=0;i<lines.length;i++)
          if(lines[i].toLowerCase().contains(_query.toLowerCase())) i,
      ];
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          SelectableText(result.name,style:Theme.of(context).textTheme.titleMedium),
          Text('${result.size} byte • hanya lokal, read-only'),
          const Text('Tidak menjalankan JavaScript, HTML, atau kode lain. Indikator kredensial disembunyikan sebisa mungkin; jangan bagikan kode tanpa izin.'),
          if(result.png!=null && LocalOcr.supported)
            OutlinedButton.icon(onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(
              builder:(_)=>OcrScreen(bytes:result.png))),icon:const Icon(Icons.document_scanner),
              label:const Text('OCR gambar')),
          if(result.text!=null) ...[
            TextField(onChanged:(value)=>setState(()=>_query=value),
              decoration:const InputDecoration(labelText:'Cari teks',prefixIcon:Icon(Icons.search))),
            SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Nomor baris'),
              value:_lineNumbers,onChanged:(value)=>setState(()=>_lineNumbers=value)),
            Text('${matches.length} baris • ${result.redactedLines} disembunyikan'),
          ],
        ])),
        if(result.png!=null)
          Expanded(child:InteractiveViewer(
            minScale:0.5,maxScale:4,
            child:Center(child:Image.memory(result.png!,cacheWidth:1200,fit:BoxFit.contain,
              errorBuilder:(context,error,stack)=>const Text('PNG tidak dapat dirender.'))))),
        if(result.text!=null)
          Expanded(child:ListView.builder(
            itemCount:matches.length,
            itemBuilder:(context,index){
              final number=matches[index],line=lines[number];
              final shown=line.length>4000?'${line.substring(0,4000)} … [dipotong]':line;
              return Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:2),
                child:SelectableText(_lineNumbers?'${number+1}  $shown':shown,
                  style:const TextStyle(fontFamily:'monospace',fontSize:12)));
            })),
      ]);
    }),
  );
}
