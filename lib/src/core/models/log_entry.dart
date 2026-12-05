/// Terminal Log model — one timestamped log line with a level.

library;

import 'package:flutter/material.dart';

/// One terminal log line.
enum LogLevel { info, success, warn, error }

extension LogLevelStyle on LogLevel {
  String get label {
    switch (this) {
      case LogLevel.info:
        return 'INFO';
      case LogLevel.success:
        return 'SUCCESS';
      case LogLevel.warn:
        return 'WARN';
      case LogLevel.error:
        return 'ERROR';
    }
  }

  Color get color {
    switch (this) {
      case LogLevel.info:
        return Colors.grey;
      case LogLevel.success:
        return const Color(0xFF2DD4BF);
      case LogLevel.warn:
        return const Color(0xFFF0B429);
      case LogLevel.error:
        return const Color(0xFFEF5350);
    }
  }
}

class LogEntry {
  LogEntry({
    required this.time,
    required this.tag,
    required this.message,
    required this.level,
  });

  final DateTime time;
  final String tag;
  final String message;
  final LogLevel level;

  String get timeLabel {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }

  /// e.g. `[16:32:10] [PATCH] Hapus Iklan AdMob ... SUCCESS`
  String get line => '[$timeLabel] [$tag] $message';

  String get levelLabel => level.label;
}
