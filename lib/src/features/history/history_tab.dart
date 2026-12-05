/// Tab Riwayat — list of past projects from SharedPreferences.

library;

import 'package:flutter/material.dart';

import 'package:revapk/src/core/state/app_state.dart';
import 'package:revapk/src/core/engine/apk_engine.dart';

/// Tab Riwayat: persisted project records.
class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final items = state.history;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${items.length} entri',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextButton.icon(
              onPressed: items.isEmpty
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Hapus riwayat?'),
                          content: const Text(
                            'Semua entri riwayat proyek akan dihapus.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Batal'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Hapus'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) await state.clearHistory();
                    },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus semua'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada riwayat. Pilih APK lalu simpan pilihan script atau rebuild — entri akan muncul di sini.',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ),
        ...items.map(
          (r) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.apkName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ApkEngine.formatSize(r.apkSize)} • ${r.dateIso}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text('Status: ${r.status}'),
                  if (r.scriptIds.isNotEmpty)
                    Text(
                      'Script: ${r.scriptIds.join(', ')}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  if (r.outputPath != null)
                    SelectableText(
                      'Output: ${r.outputPath}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  SelectableText(
                    'SHA-256: ${r.sha256}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
