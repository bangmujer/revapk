/// Tab Proyek — pick an APK, show its info, ZIP structure and manifest card.

library;

import 'package:flutter/material.dart';

import 'package:revapk/src/core/state/app_state.dart';
import 'package:revapk/src/core/engine/apk_engine.dart';

/// Tab Proyek: pick an APK, show its info and its file structure.
class ProjectsTab extends StatelessWidget {
  const ProjectsTab({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final info = state.apkInfo;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih APK',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pilih file .apk dari penyimpanan HP. RevAPK membaca struktur ZIP-nya dan info package/version dari sistem Android.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final err = await state.pickApk();
                      if (err != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(err)),
                        );
                      }
                    },
                    icon: const Icon(Icons.file_open),
                    label: const Text('Pilih file APK'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (state.analyzing)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(width: 16),
                  Text('Membaca APK…'),
                ],
              ),
            ),
          ),
        if (state.analyzeError != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                state.analyzeError!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          ),
        if (info != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Info APK',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  _row('File', info.fileName),
                  _row('Ukuran', ApkEngine.formatSize(info.size)),
                  _row('Package', info.packageName ?? '— (tidak terbaca)'),
                  _row('Version', info.versionName ?? '— (tidak terbaca)'),
                  if (info.versionCode != null)
                    _row('Version code', '${info.versionCode}'),
                  _row('SHA-256', info.sha256),
                  _row('Path', info.path),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Struktur file',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${state.entries.length} entri • '
                    'AndroidManifest.xml: ${state.hasManifest ? 'ada' : 'tidak ada'} • '
                    'DEX: ${state.hasDex ? 'ada' : 'tidak ada'}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  ...state.folderSummary.entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(e.key),
                          Text('${e.value} file',
                              style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Entri utama',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  ...state.entries.take(30).map(
                        (e) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1),
                          child: Row(
                            children: [
                              Icon(
                                e.isDirectory
                                    ? Icons.folder
                                    : Icons.insert_drive_file,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  e.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                ApkEngine.formatSize(e.size),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  if (state.entries.length > 30)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '…dan ${state.entries.length - 30} entri lagi',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Manifest',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'AndroidManifest.xml di dalam APK adalah binary XML. Decode penuh (AXML → XML teks) BELUM ada di v0.1.0 — yang ditampilkan di sini adalah info package/version dari PackageManager Android dan keberadaan file manifest. Decode AXML penuh ditargetkan v0.2.0.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  _row('Manifest ada', state.hasManifest ? 'Ya' : 'Tidak'),
                  _row('Package', info.packageName ?? '—'),
                  _row('Version', info.versionName ?? '—'),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: SelectableText(value, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
