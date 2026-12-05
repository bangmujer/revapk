/// App-wide constants — no magic strings or numbers scattered in code.
///
/// Feature code should import these instead of hard-coding values.
class AppConstants {
  AppConstants._();

  /// MethodChannel name for the native (Kotlin) engine.
  static const String engineChannel = 'revapk/engine';

  /// Default VPS server URL (mode VPS, for iPhone — server is v0.2.0+).
  static const String defaultServerHost = 'https://mjr-dev.my.id';
  static const String defaultServerPath = '/revapk';
  static const String defaultServerUrl = '$defaultServerHost$defaultServerPath';

  /// SharedPreferences keys.
  static const String keyHistory = 'revapk_history_v1';
  static const String keyMode = 'revapk_mode';
  static const String keyServerUrl = 'revapk_server_url';
  static const String keyAiProvider = 'revapk_ai_provider';
  static const String keyAiApiKey = 'revapk_ai_api_key';
  static const String keyAiMaxRetry = 'revapk_ai_max_retry';
  static const String keyAiConfirmMode = 'revapk_ai_confirm_mode';

  /// Output folder under the app documents dir for rebuilt APKs.
  static const String outputFolder = 'RevAPK/output';

  /// Max terminal-log lines kept in memory (older lines are dropped).
  static const int maxLogLines = 500;

  /// AI Crash Fix Loop (AI-42, v0.8.0): default max retries.
  static const int aiMaxRetryDefault = 5;
  static const List<int> aiMaxRetryOptions = [3, 5, 10];

  /// App version (kept in sync with pubspec.yaml).
  static const String appVersion = '0.1.0';
}
