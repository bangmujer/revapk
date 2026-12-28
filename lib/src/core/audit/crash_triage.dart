/// Local Java/Kotlin stack trace triage; only identifiers, not raw messages.
library;

class CrashFrame {
  const CrashFrame(this.owner, this.method, this.source, this.line);
  final String owner, method;
  final String? source;
  final int? line;
  String get display => '$owner.$method (${source ?? "unknown"}${line == null ? "" : ":$line"})';
}

class CrashTriageReport {
  const CrashTriageReport(this.causes, this.frames, this.appFrame, this.advice);
  final List<String> causes;
  final List<CrashFrame> frames;
  final CrashFrame? appFrame;
  final List<String> advice;
}

class CrashTriage {
  static const maxChars = 200000;
  static final _cause = RegExp(r'\b((?:[A-Za-z_$][A-Za-z0-9_$]*\.)+(?:[A-Za-z_$][A-Za-z0-9_$]*)?(?:Exception|Error))(?=[:\s]|$)');
  static final _frame = RegExp(r'\bat\s+([A-Za-z_$][A-Za-z0-9_.$]{1,220})\.([A-Za-z_$<>][A-Za-z0-9_$<>]{0,80})\((?:([A-Za-z0-9_$.-]{1,100}):(\d{1,7})|Native Method|Unknown Source)\)');
  static final _package = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*(?:\.[A-Za-z_$][A-Za-z0-9_$]*)+$');

  static CrashTriageReport analyze(String input, {String? packageHint}) {
    if (input.length > maxChars) throw const FormatException('Log terlalu panjang.');
    final hint = packageHint?.trim() ?? '';
    if (hint.isNotEmpty && !_package.hasMatch(hint)) {
      throw const FormatException('Package hint tidak valid.');
    }
    final causes = <String>[];
    final frames = <CrashFrame>[];
    CrashFrame? appFrame;
    for (final line in input.split('\n')) {
      if (causes.length < 12) {
        final match = _cause.firstMatch(line);
        if (match != null && !causes.contains(match[1])) causes.add(match[1]!);
      }
      if (frames.length < 80) {
        final match = _frame.firstMatch(line);
        if (match != null) {
          final frame = CrashFrame(match[1]!, match[2]!, match[3],
            int.tryParse(match[4] ?? ''));
          frames.add(frame);
          if (appFrame == null && hint.isNotEmpty && frame.owner.startsWith('$hint.')) {
            appFrame = frame;
          }
        }
      }
    }
    final names = causes.map((cause) => cause.split('.').last).toSet();
    final advice = <String>[
      if (names.contains('NullPointerException'))
        'Periksa nilai nullable, lifecycle, dan inisialisasi state pada source debug.',
      if (names.contains('ClassNotFoundException') || names.contains('NoClassDefFoundError'))
        'Periksa dependency build, packaging DEX, dan aturan R8 pada project asli.',
      if (names.contains('UnsatisfiedLinkError'))
        'Periksa ABI library native dan pengemasan library di build target.',
      if (names.contains('SecurityException'))
        'Periksa izin runtime yang sah, manifest, dan konfigurasi pengujian.',
      if (names.contains('OutOfMemoryError'))
        'Profil alokasi, ukuran gambar/buffer, dan lifecycle resource.',
      if (names.contains('IllegalStateException'))
        'Periksa urutan lifecycle, state, dan thread yang memanggil API.',
      if (names.contains('SSLHandshakeException'))
        'Periksa konfigurasi TLS pada endpoint pengujian yang sah.',
      if (names.contains('ResourcesNotFoundException') ||
          causes.any((name) => name.endsWith('Resources\$NotFoundException')))
        'Periksa resource ID, qualifier dan hasil rebuild pada project asli.',
    ];
    if (causes.isEmpty) {
      advice.add('Tidak ada nama exception Java/Kotlin yang dikenali.');
    } else if (advice.isEmpty) {
      advice.add('Cocokkan exception dan stack frame dengan source debug dan mapping build.');
    }
    advice.add('Hipotesis statis; reproduksi pada build debug sendiri, buat satu perubahan terkontrol, rebuild dan uji ulang.');
    return CrashTriageReport(causes,frames,appFrame,advice);
  }
}
