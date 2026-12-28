/// APK audit workspace: static analysis, comparison, backup and local export.
library;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'review_screen.dart';
import '../../core/audit/apk_audit.dart';
import '../../core/audit/project_files.dart';
import 'audit_sections.dart';
import 'decode_screen.dart';
import 'log_screen.dart';
import 'inventory_screen.dart';
import 'validation_screen.dart';

/// Analysis is read-only and starts only after the user selects an APK.
class AuditScreen extends StatefulWidget {
  const AuditScreen({super.key, required this.path});
  final String path;

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  late Future<AuditReport> _scan;
  bool _busy = false;
  String? _result;
  ApkDiff? _diff;

  @override
  void initState() {
    super.initState();
    _scan = compute(ApkAudit.scan, widget.path);
  }

  Future<void> _run(Future<String> Function() task) async {
    setState(() { _busy = true; _result = null; });
    try {
      final result = await task();
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) setState(() => _result = 'Gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _compare() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom, allowedExtensions: ['apk'],
    );
    if (file == null || file.path == null) return 'Perbandingan dibatalkan.';
    final diff = await compute(ApkDiff.compareFiles, (widget.path, file.path!));
    if (mounted) setState(() => _diff = diff);
    return 'Perbandingan selesai. CRC dan ukuran bukan bukti autentisitas.';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Audit APK')),
    body: FutureBuilder<AuditReport>(
      future: _scan,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(24),
            child: SelectableText('Gagal menganalisis APK: ${snapshot.error}')));
        }
        final report = snapshot.data;
        if (report == null) return const Center(child: CircularProgressIndicator());
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text(report.fileName, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          SelectableText('SHA-256: ${report.sha256}'),
          const SizedBox(height: 12),
          const Text('Audit lokal, read-only. Tidak menjalankan APK atau mengubah kontrol keamanan.'),
          AuditSections(report: report),
          const SizedBox(height: 16),
          Text('Alat project', style: Theme.of(context).textTheme.titleLarge),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Checklist validasi'), onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ValidationScreen(report: report)))),
            OutlinedButton.icon(icon: const Icon(Icons.folder_open),
              label: const Text('Jelajah isi APK'), onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => InventoryScreen(entries: report.entries, path: widget.path)))),
            OutlinedButton.icon(icon: const Icon(Icons.groups_outlined),
              label: const Text('Review tim privat'), onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ReviewScreen(hash: report.sha256)))),
            OutlinedButton.icon(icon: const Icon(Icons.compare_arrows),
              label: const Text('Diff APK'), onPressed: _busy ? null : () => _run(_compare)),
            OutlinedButton.icon(icon: const Icon(Icons.backup_outlined),
              label: const Text('Backup asli'), onPressed: _busy ? null : () =>
                  _run(() async => 'Backup: ${await ProjectFiles.backup(widget.path, report.sha256)}')),
            OutlinedButton.icon(icon: const Icon(Icons.restore),
              label: const Text('Restore salinan'), onPressed: _busy ? null : () =>
                  _run(() async => 'Salinan: ${await ProjectFiles.restore(report.sha256)}')),
            OutlinedButton.icon(icon: const Icon(Icons.file_download_outlined),
              label: const Text('Ekspor HTML + JSON + PDF'), onPressed: _busy ? null : () =>
                  _run(() async => 'Laporan: ${await ProjectFiles.export(report)}')),
            OutlinedButton.icon(icon: const Icon(Icons.code),
              label: const Text('Decoder teks'), onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const DecodeScreen()))),
            OutlinedButton.icon(icon: const Icon(Icons.monitor_heart_outlined),
              label: const Text('Diagnostik log'), onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => LogScreen(packageHint: report.manifest?.packageName)))),
          ]),
          if (_busy) const LinearProgressIndicator(),
          if (_result != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
            child: SelectableText(_result!)),
          if (_diff != null) ...[
            Text('Hasil diff (metadata ZIP)', style: Theme.of(context).textTheme.titleMedium),
            AuditList(title: 'Ditambahkan', items: _diff!.added),
            AuditList(title: 'Dihapus', items: _diff!.removed),
            AuditList(title: 'Berubah', items: _diff!.changed),
          ],
        ]);
      },
    ),
  );
}
