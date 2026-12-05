import 'package:shared_preferences/shared_preferences.dart';

import 'package:revapk/src/core/utils/constants.dart';

/// Processing mode: on-device (Android) or via the VPS server (iPhone).
enum ProcessMode { onDevice, vps }

extension ProcessModeLabel on ProcessMode {
  String get label {
    switch (this) {
      case ProcessMode.onDevice:
        return 'Android on-device';
      case ProcessMode.vps:
        return 'VPS (untuk iPhone)';
    }
  }
}

/// Persists the processing mode + VPS server URL in SharedPreferences.
class SettingsStore {
  static const String _modeKey = AppConstants.keyMode;
  static const String _serverKey = AppConstants.keyServerUrl;

  /// Default VPS URL, assembled from parts in [AppConstants].
  static String get defaultServerUrl => AppConstants.defaultServerUrl;

  static Future<ProcessMode> loadMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_modeKey);
    return raw == 'vps' ? ProcessMode.vps : ProcessMode.onDevice;
  }

  static Future<void> saveMode(ProcessMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _modeKey,
      mode == ProcessMode.vps ? 'vps' : 'onDevice',
    );
  }

  static Future<String> loadServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_serverKey) ?? defaultServerUrl;
  }

  static Future<void> saveServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverKey, url.trim());
  }
}
