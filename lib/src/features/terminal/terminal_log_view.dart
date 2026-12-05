import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:revapk/src/core/models/log_entry.dart';
import 'package:revapk/src/core/state/app_state.dart';

/// Terminal Log view (v0.1.0 UI + v0.2.0 engine).
///
/// Shows one timestamped, color-coded log line per action
/// (pick APK, analyze, stage scripts, rebuild) — monospace, auto-scroll
/// (newest at the bottom), filterable by level, copyable, clearable.
///
/// Used by the Rebuild tab today and by project details later. The log is
/// also what AI-42 (AI Log Reader, v0.8.0) reads to fix errors.
class TerminalLogView extends StatelessWidget {
  const TerminalLogView({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.terminal, size: 18),
                SizedBox(width: 8),
                Text(
                  'Terminal Log',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                _filterChip(state, null, 'Semua'),
                ...LogLevel.values.map(
                  (l) => _filterChip(state, l, l.label),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF2D333B)),
              ),
              padding: const EdgeInsets.all(8),
              child: state.visibleLogs.isEmpty
                  ? const Text(
                      'Belum ada log. Pilih APK, stage script, atau rebuild — baris log akan muncul di sini.',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      itemCount: state.visibleLogs.length,
                      itemBuilder: (context, index) {
                        // reverse: newest at the bottom of the list.
                        final entry = state.visibleLogs[
                            state.visibleLogs.length - 1 - index];
                        return SelectableText(
                          '[${entry.levelLabel}] ${entry.line}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: entry.level.color,
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: state.logs.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: state.logText),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Log disalin ke clipboard.'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy log'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed:
                      state.logs.isEmpty ? null : () => state.clearLogs(),
                  icon: const Icon(Icons.clear_all, size: 16),
                  label: const Text('Clear'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.auto_fix_high, size: 16),
                    label: const Text('AI Fix Error (v0.8.0)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Export .txt + AI Fix Error (AI baca seluruh log) masuk v0.8.0 (AI-42).',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  /// One filter chip (Semua / INFO / SUCCESS / WARN / ERROR).
  Widget _filterChip(AppState state, LogLevel? level, String label) {
    final selected = state.logFilter == level;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => state.setLogFilter(level),
    );
  }
}
