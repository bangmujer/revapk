/// Roadmap labels distinguish a working static foundation from a full feature.
library;

/// Explicitly enumerates roadmap items touched by the audit preview.
class AuditRoadmap {
  static const _foundation = {
    'perm-sdk-libs', 'diff-apk-base-url', 'sdk-compat-patcher',
    'logcat-crash', 'security-scanner', 'view-so', 'export-report', 'ai-porting',
    'original-vs-mod', 'detect-framework', 'auto-decode-string',
    'js-multilayer-decoder', 'ai-2', 'ai-6', 'ai-structure-mapper',
    'desktop-companion-cli', 'web-dashboard', 'auto-backup-restore',
    'ai-42', 'packer-detect', 'behavior-timeline-60s', 'compare-behavior-2-versions', 'protection-map', 'protection-map-ui',
  };

  /// A foundation is not an assertion of feature completion.
  static bool hasFoundation(String id) => _foundation.contains(id);
}
