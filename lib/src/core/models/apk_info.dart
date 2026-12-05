/// Data models for APK info: one ZIP entry and the APK's identity.
///
/// These are plain data classes — no platform code lives here.
class ApkEntry {
  const ApkEntry({
    required this.name,
    required this.size,
    required this.isDirectory,
  });

  /// Full path inside the APK, e.g. `res/layout/activity_main.xml`.
  final String name;

  /// Uncompressed size in bytes.
  final int size;

  final bool isDirectory;

  /// Top-level folder (`res`, `assets`, `lib`, …) or `(root)`.
  String get topFolder {
    final idx = name.indexOf('/');
    if (idx <= 0) return '(root)';
    return name.substring(0, idx);
  }
}

/// Info about an APK file, from the native engine when available.
class ApkInfo {
  const ApkInfo({
    required this.path,
    required this.fileName,
    required this.size,
    required this.sha256,
    this.packageName,
    this.versionName,
    this.versionCode,
  });

  /// Absolute path to the APK file.
  final String path;

  /// File name only, e.g. `com.example.app.apk`.
  final String fileName;

  /// File size in bytes.
  final int size;

  /// Lower-case hex SHA-256 of the file.
  final String sha256;

  /// Package name from PackageManager, or a guess from the file name.
  final String? packageName;

  /// e.g. `1.2.3` — only from PackageManager on Android.
  final String? versionName;

  /// e.g. `42` — only from PackageManager on Android.
  final int? versionCode;

  /// Best-effort package guess from the file name, e.g.
  /// `com.example.app_v1.2.apk` -> `com.example.app`.
  static String? guessPackageFromName(String fileName) {
    final base =
        fileName.replaceAll(RegExp(r'\.apk$', caseSensitive: false), '');
    final parts = base.split('_');
    if (parts.isNotEmpty && parts.first.contains('.')) return parts.first;
    return null;
  }
}
