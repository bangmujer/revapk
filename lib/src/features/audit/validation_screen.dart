/// A local manual validation checklist bound to the exact APK SHA-256.
library;

import 'package:flutter/material.dart';
import '../../core/audit/apk_audit.dart';
import '../../core/audit/validation_log.dart';

class ValidationScreen extends StatefulWidget {
  const ValidationScreen({super.key, required this.report});
  final AuditReport report;

  @override
  State<ValidationScreen> createState() => _ValidationScreenState();
}

class _ValidationScreenState extends State<ValidationScreen> {
  final Map<String, ValidationOutcome> _values = {};
  bool _loading = true, _saving = false;
  String? _savedAt, _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final log = await ValidationLog.load(widget.report.sha256);
      if (mounted) setState(() {
        _values.addAll(log.outcomes);
        _savedAt = log.savedAt;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal membaca catatan.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() { _saving = true; _error = null; });
    try {
      await ValidationLog.save(widget.report.sha256, _values);
      final saved = await ValidationLog.load(widget.report.sha256);
      if (mounted) setState(() => _savedAt = saved.savedAt);
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal menyimpan catatan.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _label(ValidationOutcome value) => switch (value) {
    ValidationOutcome.pending => 'Belum diuji',
    ValidationOutcome.passed => 'Lulus (manual)',
    ValidationOutcome.failed => 'Gagal (manual)',
    ValidationOutcome.notApplicable => 'Tidak relevan',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Checklist validasi')),
    body: _loading ? const Center(child: CircularProgressIndicator()) :
      ListView(padding: const EdgeInsets.all(16), children: [
        Text(widget.report.fileName, style: Theme.of(context).textTheme.titleLarge),
        SelectableText(widget.report.sha256),
        const SizedBox(height: 12),
        const Text('Catat hasil pengujian yang Anda lakukan pada build milik sendiri. Status ini tidak membuktikan proteksi aktif atau terlewati. Catatan disimpan lokal per hash APK.'),
        for (final layer in widget.report.layers)
          Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(layer.name, style: Theme.of(context).textTheme.titleMedium),
              Text('Indikator statis: ${layer.score}/100'),
              Text(layer.advice),
              DropdownButton<ValidationOutcome>(
                isExpanded: true,
                value: _values[layer.name] ?? ValidationOutcome.pending,
                items: ValidationOutcome.values.map((v) => DropdownMenuItem(value: v, child: Text(_label(v)))).toList(),
                onChanged: _saving ? null : (value) {
                  if (value != null) setState(() { _values[layer.name] = value; _savedAt = null; });
                },
              ),
            ],
          ))),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Simpan hasil manual'),
        ),
        if (_savedAt != null) Text('Terakhir tersimpan: $_savedAt'),
        if (_error != null) Text(_error!, style: const TextStyle(color: Colors.redAccent)),
      ]),
  );
}
