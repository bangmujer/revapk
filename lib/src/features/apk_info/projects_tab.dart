/// Tab Proyek — pick an APK, show its info, ZIP structure and manifest card.

library;

import 'package:flutter/material.dart';

import 'package:revapk/src/core/state/app_state.dart';
import 'package:revapk/src/core/engine/apk_engine.dart';
import 'package:revapk/src/features/audit/audit_screen.dart';
import 'package:revapk/src/features/audit/vps_screen.dart';
import 'package:revapk/src/features/audit/library_screen.dart';
import 'package:revapk/src/features/audit/batch_screen.dart';
import 'package:revapk/src/features/audit/installed_screen.dart';
import 'package:revapk/src/features/audit/source_edit_screen.dart';
import 'package:revapk/src/features/audit/ocr_screen.dart';
import 'package:revapk/src/core/audit/local_ocr.dart';
import 'package:revapk/src/features/audit/developer_screen.dart';
import 'package:revapk/src/features/audit/split_archive_screen.dart';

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
                    onPressed: state.analyzing || state.rebuilding ? null : () async {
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
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const LibraryScreen(),
          )), icon: const Icon(Icons.inventory_2_outlined),
          label: const Text('Library backup APK'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const BatchScreen(),
          )),
          icon: const Icon(Icons.playlist_add_check),
          label: const Text('Audit batch APK'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const SplitArchiveScreen(),
          )), icon: const Icon(Icons.folder_zip_outlined),
          label: const Text('Inspeksi & ekspor APKS / APKM / XAPK'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const SourceEditScreen(),
          )), icon: const Icon(Icons.edit_note),
          label: const Text('Editor source Smali / XML'),
        ),
        if (LocalOcr.supported)
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const OcrScreen(),
            )), icon: const Icon(Icons.document_scanner),
            label: const Text('OCR gambar lokal'),
          ),
        if (ApkEngine.hasNativeEngine)
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const InstalledScreen(),
            )),
            icon: const Icon(Icons.download_outlined),
            label: const Text('Ekspor APK debug terinstal'),
          ),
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
          if(ApkEngine.hasNativeEngine)
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => DeveloperScreen(path:info.path,sha256:info.sha256,
                  dexEntries:state.entries.map((e)=>e.name).where((name)=>RegExp(r'^classes(?:[2-9]|[1-9][0-9]+)?\.dex$').hasMatch(name)).toList()),
              )), icon: const Icon(Icons.build_circle_outlined),
              label: const Text('Workspace DEX developer'),
            ),
          ElevatedButton.icon(
            onPressed: state.analyzing || state.rebuilding ? null : () {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => AuditScreen(path: info.path),
              ));
            },
            icon: const Icon(Icons.shield_outlined),
            label: const Text('Audit APK & Protection Map'),
          ),
          OutlinedButton.icon(
            onPressed: state.analyzing || state.rebuilding ? null : () {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => VpsScreen(path: info.path, serverUrl: state.serverUrl),
              ));
            },
            icon: const Icon(Icons.cloud_outlined),
            label: const Text('Audit lewat VPS'),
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
                    'AndroidManifest.xml adalah binary XML. Buka Audit APK untuk metadata SDK, permission dan komponen dari AXML. Editor/re-encode manifest belum tersedia.',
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
