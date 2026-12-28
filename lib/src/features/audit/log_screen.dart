/// Review manually provided logcat logs and compare first-minute indicators.
library;

import 'package:flutter/material.dart';
import '../../core/audit/log_diagnostics.dart';

/// Offline log diagnostics, with two snapshots for comparison.
class LogScreen extends StatefulWidget {
  const LogScreen({super.key});

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  final _before = TextEditingController();
  final _after = TextEditingController();
  List<DiagnosticEvent>? _a;
  List<DiagnosticEvent>? _b;
  String? _error;

  void _analyze() {
    setState(() {
      _error = null;
      try {
        _a = LogDiagnostics.read(_before.text);
        _b = LogDiagnostics.read(_after.text);
      } on FormatException catch (e) {
        _a = null; _b = null; _error = e.message;
      }
    });
  }

  @override
  void dispose() {
    _before.dispose(); _after.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Diagnostik log')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Tempel logcat app sendiri dari test yang sah. Perbandingan menghitung indikator selama 60 detik pertama relatif terhadap timestamp log; ini bukan monitoring live atau AI.'),
      TextField(controller: _before, maxLength: LogDiagnostics.maxChars, maxLines: 6,
          decoration: const InputDecoration(labelText: 'Log A')),
      TextField(controller: _after, maxLength: LogDiagnostics.maxChars, maxLines: 6,
          decoration: const InputDecoration(labelText: 'Log B (opsional)')),
      FilledButton(onPressed: _analyze, child: const Text('Analisis log')),
      if (_error != null) Text(_error!),
      if (_a != null && _b != null) ...[
        const SizedBox(height: 16),
        Text('Timeline 60 detik', style: Theme.of(context).textTheme.titleMedium),
        for (final category in LogDiagnostics.advice.keys)
          ListTile(title: Text(category), subtitle: Text(LogDiagnostics.advice[category]!),
            trailing: Text('${LogDiagnostics.firstMinute(_a!)[category] ?? 0} → '
              '${LogDiagnostics.firstMinute(_b!)[category] ?? 0}')),
        const Text('Baris terklasifikasi (maks. 500 per log; tanpa menyimpan nilai mentah)'),
        for (final event in _a!.take(100)) Text(
          'A #${event.line}: ${event.category} · ${event.elapsedSeconds?.toStringAsFixed(2) ?? "?"} s'),
        for (final event in _b!.take(100)) Text(
          'B #${event.line}: ${event.category} · ${event.elapsedSeconds?.toStringAsFixed(2) ?? "?"} s'),
      ],
    ]),
  );
}
