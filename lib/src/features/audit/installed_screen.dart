/// Explicit export of visible developer-owned Android debug APKs.
library;

import 'package:flutter/material.dart';
import '../../core/engine/apk_engine.dart';
import 'audit_screen.dart';

class InstalledScreen extends StatefulWidget {
  const InstalledScreen({super.key});

  @override
  State<InstalledScreen> createState() => _InstalledScreenState();
}

class _InstalledScreenState extends State<InstalledScreen> {
  late final Future<List<Map<String, String>>> _apps;
  List<Map<String, String>> _copies = [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _apps = ApkEngine.listDebugApps();
  }

  Future<void> _export(String package) async {
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Ekspor APK debug?'),
      content: Text('Buat salinan lokal base APK dan split milik $package. Tidak menyalin data aplikasi atau mengubah instalasi. Lanjutkan hanya jika Anda memiliki izin.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ekspor')),
      ],
    ));
    if (ok != true || !mounted) return;
    setState(() { _busy = true; _error = null; _copies = []; });
    try {
      final data = await ApkEngine.exportDebugApp(package);
      if (mounted) setState(() => _copies = data);
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal menyalin APK debug atau paket berubah.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ekspor APK debug')),
    body: FutureBuilder<List<Map<String, String>>>(
      future: _apps,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Gagal membaca aplikasi debug.'));
        final apps = snapshot.data;
        if (apps == null) return const Center(child: CircularProgressIndicator());
        return ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Android saja. Hanya aplikasi debug yang terlihat melalui launcher. Base dan split tetap terpisah, tidak di-root atau digabung.'),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Text(_error!),
          if (_copies.isNotEmpty) ...[
            const Text('Salinan tersimpan dan hash terverifikasi.'),
            for (final copy in _copies) ListTile(
              title: Text(copy['name'] ?? 'APK'),
              subtitle: SelectableText('${copy['sha256']}\n${copy['path']}'),
              onTap: copy['path'] == null ? null : () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => AuditScreen(path: copy['path']!))),
            ),
          ],
          if (apps.isEmpty) const Text('Tidak ada aplikasi developer debug yang terlihat.'),
          for (final app in apps) ListTile(
            title: Text(app['label'] ?? app['package'] ?? 'APK'),
            subtitle: Text(app['package'] ?? ''),
            trailing: const Icon(Icons.download_outlined),
            onTap: _busy || app['package'] == null ? null : () => _export(app['package']!),
          ),
        ]);
      },
    ),
  );
}
