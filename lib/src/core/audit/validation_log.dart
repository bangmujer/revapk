/// User-recorded test results for the six protection layers, never inferred.
library;

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

enum ValidationOutcome { pending, passed, failed, notApplicable }

class ValidationLog {
  const ValidationLog(this.outcomes, this.savedAt);
  final Map<String, ValidationOutcome> outcomes;
  final String? savedAt;

  static String _key(String hash) {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) {
      throw const FormatException('Invalid APK hash');
    }
    return 'revapk.validation.$hash';
  }

  static Future<ValidationLog> load(String hash) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(hash));
    if (raw == null) return const ValidationLog({}, null);
    try {
      final doc = jsonDecode(raw) as Map<String, dynamic>;
      final states = doc['outcomes'] as Map<String, dynamic>;
      return ValidationLog({
        for (final item in states.entries)
          item.key: ValidationOutcome.values.firstWhere(
            (v) => v.name == item.value, orElse: () => ValidationOutcome.pending),
      }, doc['savedAt'] as String?);
    } catch (_) {
      return const ValidationLog({}, null);
    }
  }

  static Future<void> save(String hash, Map<String, ValidationOutcome> outcomes) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(_key(hash), jsonEncode({
      'outcomes': outcomes.map((key, value) => MapEntry(key, value.name)),
      'savedAt': DateTime.now().toUtc().toIso8601String(),
      'evidence': 'user-recorded, not verified by RevAPK',
    }));
    if (!ok) throw StateError('Catatan tidak tersimpan.');
  }
}
