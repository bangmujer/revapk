/// APK signer — apksig v1/v2/v3/v4 (feature 23, Keystore manager).
///
/// v0.1.0: NOT IMPLEMENTED. Rebuild output is unsigned on purpose and is
/// labelled so in the UI. Full signing lands in v0.2.0.
///
/// This file defines the interface + keystore model so the rebuild flow
/// and the keystore manager can be built against it.
enum SignatureScheme { v1, v2, v3, v4 }

/// A signing key entry (keystore alias + key). v0.2.0.
class SigningKey {
  const SigningKey({
    required this.alias,
    required this.keystorePath,
    required this.schemes,
  });

  final String alias;
  final String keystorePath;
  final List<SignatureScheme> schemes;
}

/// Interface for signing a rebuilt APK. v0.2.0.
abstract class ApkSigner {
  /// False in v0.1.0 — signing is not implemented yet.
  static bool get available => false;

  /// Signs [apkPath] with [key] and writes the signed APK to [outputPath].
  Future<String> sign(String apkPath, SigningKey key, String outputPath);

  /// Verifies the signature of [apkPath]; returns true when valid.
  Future<bool> verify(String apkPath);
}
