/// Expandable, evidence-backed audit cards and compatibility controls.
library;

import 'package:flutter/material.dart';
import '../../core/audit/apk_audit.dart';

/// Render manifest facts, structure, protection indicators and SDK checks.
class AuditSections extends StatefulWidget {
  const AuditSections({super.key, required this.report});
  final AuditReport report;

  @override
  State<AuditSections> createState() => _AuditSectionsState();
}

class _AuditSectionsState extends State<AuditSections> {
  int _sdk = 34;
  String _abi = 'arm64-v8a';

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final m = r.manifest;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 12),
      Card(child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Manifest & struktur', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _fact('Package', m?.packageName),
          _fact('Version', m?.versionName),
          _fact('minSdk / targetSdk / maxSdk',
              '${m?.minSdk ?? "?"} / ${m?.targetSdk ?? "?"} / ${m?.maxSdk ?? "?"}'),
          _fact('ZIP entries', r.entries.length.toString()),
          _fact('Framework', r.frameworks.isEmpty ? 'Belum terdeteksi' : r.frameworks.join(', ')),
          _fact('ABI', r.abis.isEmpty ? 'Tidak ditemukan library native' : r.abis.join(', ')),
          AuditList(title: 'Permission', items: m?.permissions ?? const []),
          AuditList(title: 'Komponen', items: m?.components ?? const []),
          AuditList(title: 'Library manifest', items: m?.libraries ?? const []),
          AuditList(title: 'Native .so', items: r.nativeLibs),
          AuditList(title: 'JavaScript / bundle', items: r.jsFiles),
          AuditList(title: 'Header DEX', items: r.dex.entries.map((e) =>
            '${e.key}: ${e.value['classes']} class, ${e.value['methods']} method ID').toList()),
          AuditList(title: 'DEX class & method ID (bukan call graph)', items: [
            for (final file in r.extended.dex.entries)
              for (final name in file.value.classes)
                '${file.key}: $name · ${file.value.methodRefs[name]?.join(', ') ?? "—"}',
          ]),
          AuditList(title: 'Kategori referensi API', items: [
            for(final file in r.extended.dex.entries)
              for(final category in file.value.categories.entries)
                '${file.key}: ${category.key} · ${category.value}',
          ]),
          AuditList(title: 'Header ELF', items: [
            for(final e in r.extended.elf.entries) '${e.key}: ${e.value}',
          ]),
          AuditList(title: 'Indikator kredensial (nilai tidak ditampilkan)', items: [
            for(final e in r.extended.secretIndicators.entries) '${e.key}: ${e.value}',
          ]),
          const Text('Indikator kredensial bersifat heuristik dan bukan bukti kebocoran. Jalankan audit hanya pada APK dengan izin.'),
          if(r.extended.warnings.isNotEmpty)
            AuditList(title: 'Batas analisis tambahan',items:r.extended.warnings),
        ]),
      )),
      Card(child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Kompatibilitas Android', style: Theme.of(context).textTheme.titleMedium),
          const Text('Pilih target untuk memeriksa deklarasi SDK dan ABI.'),
          DropdownButton<int>(
            value: _sdk, isExpanded: true,
            items: List.generate(16, (i) => i + 21).map((api) =>
                DropdownMenuItem(value: api, child: Text('API $api'))).toList(),
            onChanged: (api) { if (api != null) setState(() => _sdk = api); },
          ),
          DropdownButton<String>(
            value: _abi, isExpanded: true,
            items: const ['arm64-v8a', 'armeabi-v7a', 'x86', 'x86_64']
                .map((abi) => DropdownMenuItem(value: abi, child: Text(abi))).toList(),
            onChanged: (abi) { if (abi != null) setState(() => _abi = abi); },
          ),
          ...r.compatibility(_sdk, _abi).map((note) => Padding(
            padding: const EdgeInsets.only(bottom: 6), child: Text('• $note'))),
        ]),
      )),
      Card(child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Indikator konfigurasi: ${r.riskScore}/100',
              style: Theme.of(context).textTheme.titleMedium),
          const Text('Skor heuristik: 25 per indikator eksplisit, bukan penilaian malware atau sertifikasi keamanan.'),
          ...r.risks.map((risk) => Text('• $risk')),
          if (r.risks.isEmpty) const Text('Tidak ada indikator yang cocok dengan aturan terbatas ini.'),
        ]),
      )),
      const SizedBox(height: 16),
      Text('Protection Map', style: Theme.of(context).textTheme.titleLarge),
      const Text('Skor adalah kekuatan indikasi: 0 = belum diketahui, 25 = petunjuk lemah, 60 = marker statis. Tidak menilai apakah proteksi aktif.'),
      ...r.layers.map((layer) => Card(child: ExpansionTile(
        leading: Icon(layer.score > 0 ? Icons.shield_outlined : Icons.help_outline),
        title: Text(layer.name), subtitle: Text('${layer.status} • ${layer.score}/100'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          LinearProgressIndicator(value: layer.score / 100),
          const SizedBox(height: 8),
          if (layer.evidence.isEmpty) const Text('Tidak ada marker yang ditemukan pada cakupan analisis ini.'),
          ...layer.evidence.map((item) => Text('• $item')),
          const SizedBox(height: 8),
          Text('Validasi: ${layer.advice}'),
        ],
      ))),
      if (r.warnings.isNotEmpty) AuditList(title: 'Batas & peringatan analisis', items: r.warnings),
    ]);
  }

  Widget _fact(String label, String? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Text('$label: ${value ?? "Tidak diketahui"}'),
  );
}

/// A bounded list with counts; never silently labels an empty list as safe.
class AuditList extends StatelessWidget {
  const AuditList({super.key, required this.title, required this.items});
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero, title: Text('$title (${items.length})'),
    children: [
      if (items.isEmpty) const Text('Tidak ada data.'),
      ...items.take(100).map((item) => Align(alignment: Alignment.centerLeft,
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 3),
          child: SelectableText(item)))),
      if (items.length > 100) Text('${items.length - 100} entri lainnya tidak ditampilkan.'),
    ],
  );
}
