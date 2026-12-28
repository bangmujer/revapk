/// Search the bounded ZIP inventory without extracting or executing files.
library;

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/audit/media_export.dart';
import '../../core/audit/apk_archive.dart';
import '../../core/audit/asset_preview.dart';
import 'asset_preview_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.entries, required this.path});
  final String path;
  final List<AuditEntry> entries;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String _query = '', _filter = 'Semua';
  String? _exportStatus;
  bool _busy=false;

  Future<void> _exportMedia(AuditEntry entry) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Ekspor media lokal?'),
      content:Text('Salin ${entry.name} ke penyimpanan RevAPK. Hanya untuk aset milik sendiri atau berizin; format tidak dijalankan atau diverifikasi sebagai media.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Ekspor'))]));
    if(ok!=true||!mounted)return;
    setState(()=>_busy=true);
    try{
      final bytes=await compute(MediaExport.read,(widget.path,entry));
      final root=await getApplicationDocumentsDirectory();
      final output=await MediaExport.save(Directory('${root.path}/RevAPK/media'),entry,bytes);
      if(mounted)setState(()=>_exportStatus='Media: $output');
    }catch(e){if(mounted)setState(()=>_exportStatus='Gagal: $e');}
    finally{if(mounted)setState(()=>_busy=false);}
  }

  bool _matches(AuditEntry entry) {
    final name = entry.name.toLowerCase();
    if (!name.contains(_query.toLowerCase())) return false;
    return switch (_filter) {
      'DEX' => name.endsWith('.dex'),
      'Native' => name.endsWith('.so'),
      'JavaScript' => name.endsWith('.js') || name.endsWith('.jsbundle') || name.endsWith('index.android.bundle'),
      'Resource' => name.startsWith('res/') || name == 'resources.arsc',
      'Asset' => name.startsWith('assets/'),
      'Media' => MediaExport.supports(entry),
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.entries.where(_matches).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Jelajah isi APK')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Cari path file'),
            ),
            DropdownButton<String>(
              value: _filter,
              isExpanded: true,
              items: const ['Semua', 'DEX', 'Native', 'JavaScript', 'Resource', 'Asset', 'Media']
                .map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
              onChanged: (value) { if (value != null) setState(() => _filter = value); },
            ),
            Text('${items.length} entri • tap teks/PNG untuk preview, ikon unduh untuk media'),
            if(_busy)const LinearProgressIndicator(),
            if(_exportStatus!=null)SelectableText(_exportStatus!),
          ],
        )),
        Expanded(child: items.isEmpty
          ? const Center(child: Text('Tidak ada entri yang cocok.'))
          : ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final e = items[index];
              return ListTile(
                leading: Icon(e.isDirectory ? Icons.folder_outlined : Icons.insert_drive_file_outlined),
                title: SelectableText(e.name),
                subtitle: Text('${e.size} byte • CRC ${e.crc.toRadixString(16).padLeft(8, "0")}'),
                trailing: MediaExport.supports(e)?IconButton(
                  tooltip:'Ekspor media',icon:const Icon(Icons.download_outlined),
                  onPressed:_busy?null:()=>_exportMedia(e)):
                  AssetPreview.supports(e)?const Icon(Icons.visibility_outlined):null,
                onTap: AssetPreview.supports(e)?()=>Navigator.of(context).push(
                  MaterialPageRoute<void>(builder:(_)=>AssetPreviewScreen(path:widget.path,entry:e))):null,
              );
            },
          )),
      ]),
    );
  }
}
