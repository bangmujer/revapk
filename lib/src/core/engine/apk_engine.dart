/// Engine bridge — Dart side of the native (Kotlin) engine + pure-Dart ZIP fallback.

library;

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/apk_info.dart';
import '../utils/constants.dart';
import '../utils/format_utils.dart';
import '../utils/hash_utils.dart';

/// Bridge to the native (Kotlin) engine on Android.
///
/// On non-Android platforms the pure-Dart ZIP fallback is used for listing,
/// and native-only operations report themselves as unavailable instead of
/// pretending to work.
///
/// File layout: `ApkEntry`/`ApkInfo` live in `../models/apk_info.dart`,
/// constants in `../utils/constants.dart`.
class ApkEngine {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.engineChannel);

  static bool get hasNativeEngine {
    if (kIsWeb) return false;
    return Platform.isAndroid;
  }

  /// SHA-256 of a file, computed in Dart (works everywhere).
  /// Delegates to [HashUtils.sha256OfFile].
  static Future<String> sha256Of(File file) => HashUtils.sha256OfFile(file);

  /// List ZIP entries of [apkPath].
  ///
  /// Tries the native engine first on Android (fast, no full read into
  /// memory); falls back to the pure-Dart `archive` reader.
  static Future<List<ApkEntry>> listZipEntries(String apkPath) async {
    if (hasNativeEngine) {
      try {
        final result = await _channel.invokeMethod<List<dynamic>>(
          'listZipEntries',
          {'path': apkPath},
        );
        if (result != null) {
          return result.map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return ApkEntry(
              name: m['name'] as String? ?? '',
              size: m['size'] as int? ?? 0,
              isDirectory: m['isDirectory'] as bool? ?? false,
            );
          }).toList();
        }
      } on PlatformException {
        // Fall through to the Dart reader below.
      }
    }
    final bytes = await File(apkPath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    return archive.files
        .map(
          (f) => ApkEntry(
            name: f.name,
            size: f.size,
            isDirectory: f.isDirectory,
          ),
        )
        .toList();
  }

  /// Package / version info for an APK.
  ///
  /// On Android this uses PackageManager.getPackageArchiveInfo (real data).
  /// Elsewhere only file-based facts are returned.
  static Future<ApkInfo> getApkInfo(String apkPath) async {
    final file = File(apkPath);
    final size = await file.length();
    final hash = await sha256Of(file);
    final fileName = apkPath.split(Platform.pathSeparator).last;

    String? packageName;
    String? versionName;
    int? versionCode;

    if (hasNativeEngine) {
      try {
        final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
          'getApkInfo',
          {'path': apkPath},
        );
        if (result != null) {
          packageName = result['packageName'] as String?;
          versionName = result['versionName'] as String?;
          final vc = result['versionCode'];
          if (vc is int) versionCode = vc;
        }
      } on PlatformException {
        // Keep file-based facts only.
      }
    }

    packageName ??= ApkInfo.guessPackageFromName(fileName);

    return ApkInfo(
      path: apkPath,
      fileName: fileName,
      size: size,
      sha256: hash,
      packageName: packageName,
      versionName: versionName,
      versionCode: versionCode,
    );
  }

  /// Extract the APK into the app cache dir. Returns the extracted dir path.
  /// Android only — on other platforms returns null.
  static Future<String?> unzipToCache(String apkPath) async {
    if (!hasNativeEngine) return null;
    try {
      final result = await _channel.invokeMethod<String>(
        'unzipToCache',
        {'path': apkPath},
      );
      return result;
    } on PlatformException {
      return null;
    }
  }

  /// Re-zip [sourceDir] into [outputPath]. Returns the output path, or null.
  /// Android only.
  static Future<String?> rezipApk(String sourceDir, String outputPath) async {
    if (!hasNativeEngine) return null;
    try {
      final result = await _channel.invokeMethod<String>(
        'rezipApk',
        {'sourceDir': sourceDir, 'outputPath': outputPath},
      );
      return result;
    } on PlatformException {
      return null;
    }
  }

  /// Human-readable size, e.g. 31.01 MB. Delegates to [FormatUtils].
  static String formatSize(int bytes) => FormatUtils.formatSize(bytes);
}
