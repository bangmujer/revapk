/// Sequential batch audit of explicitly selected APKs.
library;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/audit/batch_audit.dart';
import '../../core/audit/project_files.dart';

class BatchScreen extends StatefulWidget {
  const BatchScreen({super.key});

  @override
  State<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState extends State<BatchScreen> {
  final _results = <BatchAuditResult>[];
  int _total = 0;
  bool _busy = false, _cancel = false;
  String? _message;

  Future<void> _pick() async {
    if (_busy) return;
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['apk'],
        allowMultiple: true,
      );
      if (!mounted || picked.isEmpty) return;
      final paths = picked.map((f) => f.path).whereType<String>().toSet().toList();
      if (paths.isEmpty || paths.length > BatchAudit.maxFiles) {
        setState(() => _message = 'Pilih 1–${BatchAudit.maxFiles} file APK lokal.');
        return;
      }
      setState(() {
        _results.clear();
        _total = paths.length;
        _busy = true;
        _cancel = false;
        _message = null;
      });
      for (final path in paths) {
        if (_cancel || !mounted) break;
        final result = await compute(BatchAudit.scanOne, path);
        if (!mounted) return;
        setState(() => _results.add(result));
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'Gagal membaca pilihan file.');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          if (_cancel) _message = 'Berhenti; hasil yang sudah selesai tetap tersedia.';
        });
      }
    }
  }

  Future<void> _export() async {
    try {
      final path = await ProjectFiles.exportBatch(BatchAudit.report(_results));
      if (mounted) setState(() => _message = 'Laporan tersimpan di: $path');
    } catch (_) {
      if (mounted) setState(() => _message = 'Ekspor gagal.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Audit batch')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Pilih hingga 20 APK yang diizinkan untuk diaudit. File dianalisis secara lokal satu per satu; tidak dijalankan atau diubah.'),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _busy ? null : _pick,
        icon: const Icon(Icons.file_open),
        label: const Text('Pilih beberapa APK'),
      ),
      if (_busy) ...[
        const SizedBox(height: 12),
        LinearProgressIndicator(value: _total == 0 ? null : _results.length / _total),
        Text('${_results.length} dari $_total selesai'),
        OutlinedButton(
          onPressed: _cancel ? null : () => setState(() => _cancel = true),
          child: const Text('Berhenti setelah file ini'),
        ),
      ],
      if (_results.isNotEmpty) ...[
        Text('${_results.where((r) => r.ok).length} berhasil • ${_results.where((r) => !r.ok).length} gagal'),
        OutlinedButton.icon(
          onPressed: _busy ? null : _export,
          icon: const Icon(Icons.save_alt),
          label: const Text('Ekspor ringkasan JSON'),
        ),
      ],
      if (_message != null) SelectableText(_message!),
      for (final result in _results)
        Card(child: ExpansionTile(
          leading: Icon(result.ok ? Icons.check_circle_outline : Icons.error_outline),
          title: Text(result.file),
          subtitle: Text(result.ok ? 'Indikator konfigurasi ${result.riskScore}/100' : result.error!),
          childrenPadding: const EdgeInsets.all(12),
          children: [
            if (result.ok) ...[
              SelectableText('SHA-256: ${result.sha256}'),
              Text('Package: ${result.package ?? "Belum terbaca"}'),
              Text('Entri: ${result.entryCount} • Peringatan: ${result.warningCount}'),
              Text('Framework: ${result.frameworks.join(", ")}'),
              for (final layer in result.layers.entries)
                Text('${layer.key}: ${layer.value}/100 (indikasi statis)'),
            ] else Text(result.error!),
          ],
        )),
    ]),
  );
}
