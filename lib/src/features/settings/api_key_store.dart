import 'package:shared_preferences/shared_preferences.dart';

import 'package:revapk/src/core/utils/constants.dart';

/// Persists the AI provider + API key (AI-20, v0.7.0).
///
/// The key is stored locally on the device only. AI needs an API key
/// (entered in Settings) or the VPS — never claim on-device AI.
class AiKeyStore {
  static Future<String?> loadProvider() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.keyAiProvider);
  }

  static Future<void> saveProvider(String provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keyAiProvider, provider);
  }

  static Future<String?> loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.keyAiApiKey);
  }

  static Future<void> saveApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keyAiApiKey, apiKey.trim());
  }

  static Future<void> clearApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.keyAiApiKey);
  }

  /// True when an API key is stored (AI can be used).
  static Future<bool> get hasApiKey async {
    final key = await loadApiKey();
    return key != null && key.isNotEmpty;
  }
}
