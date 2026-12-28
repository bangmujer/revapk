/// Search the bounded ZIP inventory without extracting or executing files.
library;

import 'package:flutter/material.dart';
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

  bool _matches(AuditEntry entry) {
    final name = entry.name.toLowerCase();
    if (!name.contains(_query.toLowerCase())) return false;
    return switch (_filter) {
      'DEX' => name.endsWith('.dex'),
      'Native' => name.endsWith('.so'),
      'JavaScript' => name.endsWith('.js') || name.endsWith('.jsbundle') || name.endsWith('index.android.bundle'),
      'Resource' => name.startsWith('res/') || name == 'resources.arsc',
      'Asset' => name.startsWith('assets/'),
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
              items: const ['Semua', 'DEX', 'Native', 'JavaScript', 'Resource', 'Asset']
                .map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
              onChanged: (value) { if (value != null) setState(() => _filter = value); },
            ),
            Text('${items.length} entri • tap teks/PNG yang didukung untuk preview'),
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
                trailing: AssetPreview.supports(e)?const Icon(Icons.visibility_outlined):null,
                onTap: AssetPreview.supports(e)?()=>Navigator.of(context).push(
                  MaterialPageRoute<void>(builder:(_)=>AssetPreviewScreen(path:widget.path,entry:e))):null,
              );
            },
          )),
      ]),
    );
  }
}
