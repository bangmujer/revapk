/// Compact, sequential audit summaries; keep at most one complete report in memory.
library;

import 'apk_audit.dart';

class BatchAuditResult {
  const BatchAuditResult({
    required this.file,
    this.sha256,
    this.package,
    this.riskScore,
    this.entryCount,
    this.frameworks = const [],
    this.layers = const {},
    this.warningCount = 0,
    this.error,
  });

  final String file;
  final String? sha256, package, error;
  final int? riskScore, entryCount;
  final List<String> frameworks;
  final Map<String, int> layers;
  final int warningCount;

  bool get ok => error == null && sha256 != null;

  Map<String, Object?> toJson() => {
    'file': file,
    'sha256': sha256,
    'package': package,
    'configurationRiskScore': riskScore,
    'entryCount': entryCount,
    'frameworks': frameworks,
    'layerIndicators': layers,
    'warningCount': warningCount,
    'error': error,
  };
}

class BatchAudit {
  static const maxFiles = 20;

  /// Isolate-friendly operation. Failed input does not abort the whole batch.
  static Future<BatchAuditResult> scanOne(String path) async {
    try {
      final report = await ApkAudit.scan(path);
      return BatchAuditResult(
        file: report.fileName,
        sha256: report.sha256,
        package: report.manifest?.packageName,
        riskScore: report.riskScore,
        entryCount: report.entries.length,
        frameworks: report.frameworks,
        layers: {for (final layer in report.layers) layer.name: layer.score},
        warningCount: report.warnings.length + report.extended.warnings.length,
      );
    } catch (_) {
      return BatchAuditResult(
        file: Uri.file(path).pathSegments.last,
        error: 'APK tidak terbaca, rusak, atau format tidak didukung.',
      );
    }
  }

  static Map<String, Object> report(List<BatchAuditResult> results) => {
    'kind': 'static-batch-audit',
    'total': results.length,
    'completed': results.where((r) => r.ok).length,
    'failed': results.where((r) => !r.ok).length,
    'results': results.map((r) => r.toJson()).toList(),
    'limitations': 'Static configuration indicators only; no execution or malware verdict.',
  };
}
