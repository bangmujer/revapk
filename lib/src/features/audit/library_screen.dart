/// Local content-addressed APK backup library. No network or auto execution.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'audit_screen.dart';

/// Open saved backup files for repeat analysis.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late Future<List<File>> _files;

  @override
  void initState() { super.initState(); _files=_load(); }

  Future<List<File>> _load() async {
    final root=await getApplicationDocumentsDirectory();
    final folder=Directory('${root.path}/RevAPK/backups');
    if(!await folder.exists()) return [];
    final files=<File>[];
    final hashName=RegExp(r'^[a-f0-9]{64}\.apk$');
    await for(final entry in folder.list(followLinks:false)) {
      if(entry is File && hashName.hasMatch(entry.uri.pathSegments.last)) files.add(entry);
      if(files.length>=500) break;
    }
    return files..sort((a,b)=>a.path.compareTo(b.path));
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Library APK')),
    body:FutureBuilder<List<File>>(
      future:_files,builder:(context,snapshot){
        if(snapshot.hasError) return const Center(child:Text('Gagal membaca library.'));
        final files=snapshot.data;
        if(files==null) return const Center(child:CircularProgressIndicator());
        if(files.isEmpty) return const Center(child:Padding(padding:EdgeInsets.all(24),
          child:Text('Belum ada backup. Pilih APK dan gunakan Backup asli di Audit APK.')));
        return ListView.builder(itemCount:files.length,itemBuilder:(context,index){
          final file=files[index];
          return ListTile(leading:const Icon(Icons.inventory_2_outlined),
            title:Text(file.uri.pathSegments.last),
            subtitle:const Text('Backup tersimpan berdasarkan SHA-256'),
            onTap:()=>Navigator.of(context).push(MaterialPageRoute<void>(
              builder:(_)=>AuditScreen(path:file.path),
            )));
        });
      }),
  );
}
