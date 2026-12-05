/// Decompile service — turns an APK into readable sources.
///
/// v0.1.0: STAGED. Only ZIP listing + raw manifest info exist
/// (see `core/engine/apk_engine.dart`). The real decompile pipeline
/// (apktool / jadx / baksmali via the VPS engine in v0.2.0) is not built yet.
///
/// This file defines the interface so the UI and AI features can be written
/// against it without depending on an implementation that does not exist.
enum DecompileStage {
  resources,
  manifest,
  smali,
  java,
  assets,
  nativeLibs,
}

/// Result of one decompile run (v0.2.0+).
class DecompileResult {
  const DecompileResult({
    required this.outputDir,
    required this.stagesDone,
    required this.fileCount,
  });

  /// Directory holding the decompiled output.
  final String outputDir;

  /// Stages that completed.
  final List<DecompileStage> stagesDone;

  /// Total files produced.
  final int fileCount;
}

/// Interface for the decompile engine (VPS in v0.2.0, on-device where
/// possible later). v0.1.0 has no implementation — callers must check
/// [DecompileService.available] first.
abstract class DecompileService {
  /// False in v0.1.0 — no decompile engine is wired up yet.
  static bool get available => false;

  /// Decompiles [apkPath] into [outputDir]. v0.2.0.
  Future<DecompileResult> decompile(String apkPath, String outputDir);
}
