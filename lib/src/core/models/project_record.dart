/// Project record model — one history entry (APK, date, scripts, status).

library;

import 'dart:convert';

/// One project entry in the history log.
class ProjectRecord {
  ProjectRecord({
    required this.apkName,
    required this.apkPath,
    required this.apkSize,
    required this.sha256,
    required this.dateIso,
    required this.scriptIds,
    required this.status,
    this.outputPath,
  });

  final String apkName;
  final String apkPath;
  final int apkSize;
  final String sha256;
  final String dateIso;
  final List<String> scriptIds;
  final String status;
  final String? outputPath;

  Map<String, dynamic> toJson() => {
        'apkName': apkName,
        'apkPath': apkPath,
        'apkSize': apkSize,
        'sha256': sha256,
        'dateIso': dateIso,
        'scriptIds': scriptIds,
        'status': status,
        'outputPath': outputPath,
      };

  factory ProjectRecord.fromJson(Map<String, dynamic> json) => ProjectRecord(
        apkName: json['apkName'] as String? ?? '',
        apkPath: json['apkPath'] as String? ?? '',
        apkSize: json['apkSize'] as int? ?? 0,
        sha256: json['sha256'] as String? ?? '',
        dateIso: json['dateIso'] as String? ?? '',
        scriptIds: (json['scriptIds'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        status: json['status'] as String? ?? '',
        outputPath: json['outputPath'] as String?,
      );

  String toJsonString() => jsonEncode(toJson());

  static ProjectRecord? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ProjectRecord.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
