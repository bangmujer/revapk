import 'package:flutter/material.dart';

import 'package:revapk/src/core/models/patch_script.dart';
import 'package:revapk/src/core/models/roadmap_feature.dart';
import 'package:revapk/src/core/state/app_state.dart';
import 'package:revapk/src/widgets/app_chip.dart';
import 'package:revapk/src/core/audit/roadmap_status.dart';

/// Tab Patch: pick scripts. v0.1.0 stages them only — execution is v0.2.0.
class PatchTab extends StatelessWidget {
  const PatchTab({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final enabled = state.enabledScripts.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFFF0B429)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Status v0.1.0: STAGED',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Script di bawah ini baru dipilih dan dicatat — eksekusi smali penuh (baksmali → patch → smali) belum jalan di v0.1.0 dan masuk v0.2.0. Jangan anggap APK sudah ter-patch hanya karena toggle menyala.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  '$enabled dari ${state.scripts.length} script aktif',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...state.scripts.map(
          (script) => Card(
            child: SwitchListTile(
              title: Text(script.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(script.description),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      AppChip('target: ${script.target.label}'),
                      const SizedBox(width: 6),
                      AppChip(
                        'risiko: ${script.risk.label}',
                        warning: script.risk == PatchRisk.high,
                      ),
                    ],
                  ),
                ],
              ),
              value: script.enabled,
              onChanged: (v) => state.toggleScript(script.id, v),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: state.apkInfo == null
                ? null
                : () async {
                    await state.saveCurrentAsStaged();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Pilihan script disimpan ke riwayat.'),
                        ),
                      );
                    }
                  },
            icon: const Icon(Icons.save),
            label: const Text('Simpan pilihan ke riwayat'),
          ),
        ),
        if (state.apkInfo == null)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Pilih APK dulu di tab Proyek untuk menyimpan pilihan.',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        const SizedBox(height: 20),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Roadmap v0.2.0 sampai v2.2.0',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8),
                Text(
                  'Roadmap asli tetap tercatat. Label Fondasi berarti sebagian fungsi tersedia melalui Audit APK, companion desktop, atau worker VPS. Bukan klaim fitur lengkap.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...Roadmap.sections.expand(
          (section) => [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(
                section.title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7C6CFF),
                ),
              ),
            ),
            ...section.features.map(
              (f) => Card(
                child: ListTile(
                  leading: Icon(
                    AuditRoadmap.hasFoundation(f.id) ? Icons.analytics_outlined : Icons.upcoming_outlined,
                    color: const Color(0xFF7C6CFF),
                  ),
                  title: Text(f.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.description),
                      const SizedBox(height: 4),
                      AppChip('kategori: ${f.category.label}'),
                      AppChip(AuditRoadmap.hasFoundation(f.id) ? 'Fondasi' : 'Planned'),
                    ],
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
