/// AI Structure Mapper (v0.8.0) — the app's full structure map.
///
/// Maps package -> class -> method, plus Activities/Services/Receivers/
/// Providers, resources, assets and native libs. Tapping any node makes the
/// AI explain that node's function in Bahasa Indonesia ("what is this smali
/// for, what does this method do, called from where, calls what"), plus
/// end-to-end flows (e.g. MainActivity -> Login -> API), per-method and
/// per-package summaries, and generated structure documentation.
///
/// v0.1.0: MODEL ONLY. The mapper is built in v0.8.0.
enum StructureNodeKind {
  package,
  appClass,
  method,
  activity,
  service,
  receiver,
  provider,
  resource,
  asset,
  nativeLib,
}

/// One node in the structure tree.
class StructureNode {
  const StructureNode({
    required this.id,
    required this.name,
    required this.kind,
    this.children = const [],
  });

  /// Stable id, e.g. `com.example.app/com.example.app.MainActivity#onCreate`.
  final String id;

  /// Display name.
  final String name;

  final StructureNodeKind kind;

  /// Child nodes (package -> classes -> methods).
  final List<StructureNode> children;
}
