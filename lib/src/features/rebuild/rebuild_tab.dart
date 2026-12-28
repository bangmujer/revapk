import 'package:flutter/material.dart';

import 'package:revapk/src/core/state/app_state.dart';
import 'package:revapk/src/core/engine/apk_engine.dart';
import 'package:revapk/src/features/terminal/terminal_log_view.dart';

/// Tab Rebuild: re-zip the APK + Terminal Log.
///
/// Signing is a labelled TODO for v0.2.0 (see `signer.dart`).
class RebuildTab extends StatelessWidget {
  const RebuildTab({super.key, required this.state});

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
                  'Rebuild APK',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  info == null
                      ? 'Belum ada APK yang dipilih. Pilih APK di tab Proyek dulu.'
                      : 'APK: ${info.fileName} (${ApkEngine.formatSize(info.size)})',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  'Script aktif: ${state.enabledScripts.length} '
                  '(${state.enabledScripts.map((s) => s.id).join(', ')})',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: state.rebuilding || state.analyzing || info == null
                        ? null
                        : () => state.rebuild(),
                    icon: const Icon(Icons.autorenew),
                    label: Text(
                      state.rebuilding ? 'Memproses…' : 'Rebuild (re-zip)',
                    ),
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
                  'Status',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (state.rebuilding)
                  const Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text('Memproses…'),
                    ],
                  ),
                Text(state.rebuildStatus),
                if (state.extractedDir != null) ...[
                  const SizedBox(height: 8),
                  Text('Folder ekstrak: ${state.extractedDir}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
                if (state.outputPath != null) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    'Output: ${state.outputPath}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TerminalLogView(state: state),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Batas v0.1.0 — baca dulu',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8),
                Text(
                  '• Rebuild v0.1.0 = ekstrak (unzip) + susun ulang (re-zip). Membuktikan round-trip ZIP bekerja.\n'
                  '• APK hasil BELUM DI-SIGN. Signing penuh (apksig v1+v2) masuk v0.2.0, jadi APK hasil v0.1.0 belum bisa di-install langsung.\n'
                  '• Eksekusi script patch smali juga v0.2.0 — rebuild v0.1.0 belum menerapkan patch apa pun.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
