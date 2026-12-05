import 'package:flutter/foundation.dart';

import 'package:revapk/src/core/models/log_entry.dart';
import 'package:revapk/src/core/utils/constants.dart';

/// Terminal Log store — holds the log lines + level filter.
///
/// Mixed into [AppState] so every tab reads the same log. v0.1.0 logs real
/// actions (pick APK, analyze, stage scripts, rebuild); v0.2.0 adds
/// per-stage decompile/rebuild lines; v0.8.0 lets AI-42 read this log.
mixin LogStore on ChangeNotifier {
  /// All log lines (newest last), capped at [AppConstants.maxLogLines].
  final List<LogEntry> logs = [];

  /// Level filter, or null for all levels.
  LogLevel? logFilter;

  /// Appends one log line.
  void addLog(String tag, String message, [LogLevel level = LogLevel.info]) {
    logs.add(
      LogEntry(
        time: DateTime.now(),
        tag: tag,
        message: message,
        level: level,
      ),
    );
    if (logs.length > AppConstants.maxLogLines) {
      logs.removeRange(0, logs.length - AppConstants.maxLogLines);
    }
    notifyListeners();
  }

  /// Log lines after the current level filter.
  List<LogEntry> get visibleLogs {
    if (logFilter == null) return logs;
    return logs.where((e) => e.level == logFilter).toList();
  }

  /// Sets the level filter (null = show all levels).
  void setLogFilter(LogLevel? level) {
    logFilter = level;
    notifyListeners();
  }

  /// Clears all log lines.
  void clearLogs() {
    logs.clear();
    notifyListeners();
  }

  /// Whole log as plain text (for copy / export).
  String get logText =>
      logs.map((e) => '[${e.levelLabel}] ${e.line}').join('\n');
}
