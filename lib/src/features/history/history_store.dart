import 'package:shared_preferences/shared_preferences.dart';

import 'package:revapk/src/core/models/project_record.dart';
import 'package:revapk/src/core/utils/constants.dart';

/// Project history persisted in SharedPreferences.
class HistoryStore {
  static const String _key = AppConstants.keyHistory;

  static Future<List<ProjectRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? <String>[];
    return raw
        .map(ProjectRecord.tryParse)
        .whereType<ProjectRecord>()
        .toList();
  }

  static Future<void> add(ProjectRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? <String>[];
    raw.insert(0, record.toJsonString());
    await prefs.setStringList(_key, raw.take(100).toList());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
