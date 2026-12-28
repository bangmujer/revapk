library;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/audit/split_archive.dart';

class SplitArchiveScreen extends StatefulWidget {
  const SplitArchiveScreen({super.key});

  @override
  State<SplitArchiveScreen> createState() => _SplitArchiveScreenState();
}

class _SplitArchiveScreenState extends State<SplitArchiveScreen> {
  SplitArchiveInfo? _info;
  String? _path, _message;
  bool _busy = false;

  Future<void> _pick() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final file = await FilePicker.pickFile(type: FileType.custom,
          allowedExtensions: ['apks', 'apkm', 'xapk', 'zip']);
      final path = file?.path;
      if (path == null || !mounted) return;
      setState(() {
        _info = null;
        _path = null;
      });
      final info = await compute(SplitArchive.inspect, path);
      if (mounted) setState(() {
        _info = info;
        _path = path;
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Inspeksi gagal: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() async {
    final path = _path;
    final info = _info;
    if (_busy || path == null || info == null || !info.canExport) return;
    final approved = await showDialog<bool>(context: context, builder: (ctx) =>
      AlertDialog(
        title: const Text('Ekspor bagian APK?'),
        content: const Text('Buat salinan lokal, tanpa instalasi atau merge. '
            'Lanjutkan hanya untuk APK yang Anda miliki atau diizinkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ekspor')),
        ],
      ));
    if (approved != true || !mounted) return;
    setState(() { _busy = true; _message = null; });
    try {
      final root = await getApplicationDocumentsDirectory();
      final directory = await compute(SplitArchive.export,
        (path, info.sourceSha256, '${root.path}/RevAPK/split-sets'));
      if (mounted) setState(() => _message = 'Salinan: $directory');
    } catch (error) {
      if (mounted) setState(() => _message = 'Ekspor gagal: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: AppBar(title: const Text('Arsip split APK')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Inspeksi APKS, APKM, XAPK dan ZIP secara lokal. '
            'Entri tidak digabung atau diinstal.'),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _busy ? null : _pick,
          icon: const Icon(Icons.folder_open), label: const Text('Pilih arsip')),
        if (_busy) const LinearProgressIndicator(),
        if (_message != null) SelectableText(_message!),
        if (info != null) ...[
          const SizedBox(height: 16),
          Text('${info.parts.length} bagian • ${(info.bytes / 1048576).toStringAsFixed(1)} MiB',
            style: Theme.of(context).textTheme.titleMedium),
          SelectableText('SHA-256 arsip: ${info.sourceSha256}'),
          const Text('Signature, package dan kompatibilitas antar-split belum diverifikasi.'),
          for (final part in info.parts)
            ListTile(title: Text(part.name),
              subtitle: Text('${part.size} byte'), leading: const Icon(Icons.insert_drive_file_outlined)),
          OutlinedButton.icon(onPressed: _busy || !info.canExport ? null : _export,
            icon: const Icon(Icons.save_alt), label: const Text('Ekspor semua bagian lokal')),
          if (!info.canExport)
            const Text('Ekspor mobile dibatasi 16 MiB per bagian dan 64 MiB total. '
                'Gunakan companion desktop untuk arsip lebih besar.'),
        ],
      ]),
    );
  }
}
