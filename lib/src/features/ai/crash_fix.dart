import 'package:revapk/src/features/ai/ai_service.dart';

/// Fix History Tracker (v0.8.0) — what the AI has already fixed.
///
/// Part of AI-42 Crash Fix Loop + Terminal Log. The AI stores every fix
/// applied per project so it never repeats a failed fix and can answer
/// "has this been fixed before?" / "which fixes already work in this APK?".
///
/// v0.1.0: MODEL ONLY. The tracker is built in v0.8.0.
enum FixOutcome { success, failed }

/// One applied fix, stored per project.
class FixRecord {
  const FixRecord({
    required this.error,
    required this.file,
    this.method,
    required this.patch,
    required this.appliedAtIso,
    required this.outcome,
    this.logBefore,
    this.logAfter,
  });

  /// What error was fixed.
  final String error;

  /// File (smali/Java/manifest) the fix touched.
  final String file;

  /// Method inside [file], when known.
  final String? method;

  /// Patch that was applied.
  final String patch;

  /// ISO-8601 timestamp of when the fix was applied.
  final String appliedAtIso;

  /// Whether the fix worked.
  final FixOutcome outcome;

  /// Terminal log before the fix.
  final String? logBefore;

  /// Terminal log after the fix.
  final String? logAfter;
}

/// Settings for the AI Crash Fix Loop (AI-42).
class CrashFixSettings {
  const CrashFixSettings({
    this.maxRetry = AiService.maxRetryDefault,
    this.confirmMode = AiService.defaultConfirmMode,
  });

  /// Max fix attempts before the loop stops and reports (default 5).
  final int maxRetry;

  /// Confirmation mode before applying a fix.
  final AiConfirmMode confirmMode;
}
