/// Roadmap labels distinguish a working static foundation from a full feature.
library;

/// Explicitly enumerates roadmap items touched by the audit preview.
class AuditRoadmap {
  static const _foundation = {
    'translate-strings', 'deeplink-intent-tester', 'clone-app', 'slim-apk', 'install-apkm', 'dex-to-java', 'find-secrets', 'perm-sdk-libs', 'diff-apk-base-url', 'sdk-compat-patcher',
    'logcat-crash', 'keystore-manager', 'vps-queue', 'edit-resources', 'security-scanner', 'view-so', 'export-report', 'ai-porting',
    'ai-full-decompile', 'patch-theme', 'ui-injector', 'patch-profiles', 'original-vs-mod', 'detect-framework', 'auto-decode-string',
    'js-multilayer-decoder', 'secret-finder', 'crypto-finder', 'protobuf-decoder', 'hardcoded-secrets', 'ai-4', 'ai-13', 'ai-2', 'ai-6', 'ai-structure-mapper',
    'apk-library-manager', 'desktop-companion-cli', 'web-dashboard', 'auto-backup-restore',
    'method-api-map', 'manifest-editor', 'extract-installed', 'export-decode-csv', 'merge-split-aab', 'deobfuscate-mapping',
    'smali-editor', 'so-to-c', 'share-project-link', 'team-mode', 'ocr-media-extractor', 'smali-diff', 'batch-patch', 'smoke-test', 'xref-cfg', 'ai-42', 'packer-detect', 'behavior-timeline-60s', 'compare-behavior-2-versions', 'protection-map', 'protection-map-ui',
  };

  /// A foundation is not an assertion of feature completion.
  static bool hasFoundation(String id) => _foundation.contains(id);
}
