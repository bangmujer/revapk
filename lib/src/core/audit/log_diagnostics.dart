/// Offline logcat analysis for logs manually supplied from an authorized app.
library;

/// One diagnostic event. Raw messages and credentials are not retained.
class DiagnosticEvent {
  const DiagnosticEvent(this.line, this.category, this.elapsedSeconds);
  final int line;
  final String category;
  final double? elapsedSeconds;
}

/// Heuristic log classification and first-minute timeline. No log collection.
class LogDiagnostics {
  static const maxChars = 200000;
  static const maxEvents = 500;
  static final _timestamp = RegExp(r'^\d\d-\d\d\s+(\d\d):(\d\d):(\d\d)\.(\d{3})');
  static const advice = {
    'Crash': 'Periksa stack trace dan source build debug pada exception pertama.',
    'ANR': 'Periksa pekerjaan berat di main thread dan operasi I/O.',
    'Memori': 'Profil alokasi dan ukuran buffer dengan Android Studio.',
    'Jaringan': 'Periksa koneksi, konfigurasi TLS dan endpoint test yang sah.',
    'Permission': 'Periksa deklarasi manifest dan izin runtime yang diperlukan.',
    'Lifecycle': 'Cocokkan event lifecycle dengan skenario test yang dijalankan.',
  };

  /// Classify only known patterns; do not store the raw log line.
  static List<DiagnosticEvent> read(String input) {
    if (input.length > maxChars) throw const FormatException('Log terlalu panjang');
    final events = <DiagnosticEvent>[];
    double? start;
    final lines = input.split('\n');
    for (var i = 0; i < lines.length && events.length < maxEvents; i++) {
      final line = lines[i];
      final match = _timestamp.firstMatch(line);
      double? elapsed;
      if (match != null) {
        final hour = int.parse(match[1]!), minute = int.parse(match[2]!),
            second = int.parse(match[3]!);
        if (hour < 24 && minute < 60 && second < 60) {
          final now = hour * 3600 + minute * 60 + second + int.parse(match[4]!) / 1000;
          start ??= now;
          elapsed = now - start;
          if (elapsed < 0) elapsed = null; // No date/midnight inference.
        }
      }
      final lower = line.toLowerCase();
      final category = lower.contains('fatal exception') || lower.contains('androidruntime')
          ? 'Crash'
          : lower.contains('anr in ') ? 'ANR'
          : lower.contains('outofmemoryerror') ? 'Memori'
          : lower.contains('sslhandshakeexception') || lower.contains('unknownhostexception')
              ? 'Jaringan'
          : lower.contains('securityexception') || lower.contains('permission denial')
              ? 'Permission'
          : lower.contains('activitytaskmanager') || lower.contains('activitymanager')
              ? 'Lifecycle' : null;
      if (category != null) events.add(DiagnosticEvent(i + 1, category, elapsed));
    }
    return events;
  }

  /// Count events in the first minute relative to the supplied log's start.
  static Map<String, int> firstMinute(List<DiagnosticEvent> events) {
    final result = <String, int>{};
    for (final e in events) {
      final elapsed = e.elapsedSeconds;
      if (elapsed != null && elapsed < 60) {
        result.update(e.category, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return result;
  }
}
