import 'package:revapk/src/core/utils/constants.dart';

/// Confirmation mode for AI actions (AI-42 + AI-43, v0.8.0).
///
/// - [auto]: apply immediately, no questions.
/// - [askFirst]: show the fix + reason + risk, apply only when the user
///   agrees (default).
/// - [tutorOnly]: AI only explains + gives the fix code, the user applies
///   it manually.
enum AiConfirmMode { auto, askFirst, tutorOnly }

extension AiConfirmModeLabel on AiConfirmMode {
  String get label {
    switch (this) {
      case AiConfirmMode.auto:
        return 'Auto';
      case AiConfirmMode.askFirst:
        return 'Tanya dulu';
      case AiConfirmMode.tutorOnly:
        return 'Tutor-only';
    }
  }
}

/// AI Assistant service — explains smali/Java, finds crypto/secrets,
/// suggests patches, fixes crashes, and (v0.8.0, AI-43) runs whole goals
/// autonomously.
///
/// v0.1.0: NOT IMPLEMENTED. AI needs an API key (Settings) or the VPS —
/// never claim on-device AI before it exists. This file defines the
/// settings + interface so the rest of the app can be written against it.
class AiService {
  /// False in v0.1.0 — no AI provider is wired up yet.
  static bool get available => false;

  /// Default max retries for the AI Crash Fix Loop (AI-42).
  static const int maxRetryDefault = AppConstants.aiMaxRetryDefault;

  /// Allowed max-retry options (3 / 5 / 10) in AI Settings.
  static const List<int> maxRetryOptions = AppConstants.aiMaxRetryOptions;

  /// Default confirmation mode: ask first for risky patches, auto for
  /// low-risk fixes.
  static const AiConfirmMode defaultConfirmMode = AiConfirmMode.askFirst;
}
