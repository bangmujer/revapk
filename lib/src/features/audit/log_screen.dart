/// Review manually provided logcat logs and compare first-minute indicators.
library;

import 'package:flutter/material.dart';
import '../../core/audit/log_diagnostics.dart';
import '../../core/audit/crash_triage.dart';

/// Offline log diagnostics, with two snapshots for comparison.
class LogScreen extends StatefulWidget {
  const LogScreen({super.key, this.packageHint});
  final String? packageHint;

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  final _before = TextEditingController();
  final _after = TextEditingController();
  late final TextEditingController _package;
  CrashTriageReport? _triageA, _triageB;
  List<DiagnosticEvent>? _a;
  List<DiagnosticEvent>? _b;
  String? _error;

  @override
  void initState() {
    super.initState();
    _package = TextEditingController(text: widget.packageHint ?? '');
  }

  void _analyze() {
    setState(() {
      _error = null;
      try {
        _a = LogDiagnostics.read(_before.text);
        _b = LogDiagnostics.read(_after.text);
        _triageA = CrashTriage.analyze(_before.text, packageHint: _package.text);
        _triageB = CrashTriage.analyze(_after.text, packageHint: _package.text);
      } on FormatException catch (e) {
        _a = null; _b = null; _triageA = null; _triageB = null; _error = e.message;
      }
    });
  }

  @override
  void dispose() {
    _before.dispose(); _after.dispose(); _package.dispose();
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
      TextField(controller:_package, decoration:const InputDecoration(labelText:'Package milik sendiri (opsional)')),
      FilledButton(onPressed: _analyze, child: const Text('Analisis log')),
      if (_error != null) Text(_error!),
      if (_triageA != null) _triageCard('Triase crash A',_triageA!),
      if (_triageB != null && _after.text.trim().isNotEmpty) _triageCard('Triase crash B',_triageB!),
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

  Widget _triageCard(String title, CrashTriageReport report) => Card(child: Padding(
    padding: const EdgeInsets.all(12),
    child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:Theme.of(context).textTheme.titleMedium),
      for(final cause in report.causes) SelectableText(cause),
      Text(report.appFrame == null ? 'Frame package belum teridentifikasi.' :
        'Frame pertama yang cocok: ${report.appFrame!.display}'),
      ExpansionTile(title:Text('Stack frame (${report.frames.length})'),
        children:[for(final frame in report.frames) SelectableText(frame.display)]),
      for(final advice in report.advice) Text('• $advice'),
    ]),
  ));
}
