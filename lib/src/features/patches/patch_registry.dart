import 'package:revapk/src/core/models/patch_script.dart';
import 'package:revapk/src/core/models/roadmap_feature.dart';

/// Registry of patch scripts + the approved roadmap (features 1–105 + AI).
///
/// Single source of truth for what RevAPK can (and will) patch. UI and
/// tests read from here instead of hard-coding lists.
///
/// - v0.1.0: the 7 scripts in [PatchScript.catalogue] are staged only
///   (selected + recorded, not executed).
/// - v0.2.0+: the roadmap entries in [Roadmap.sections] — including the
///   patch registry items 1–105 — become executable one version at a time.
class PatchRegistry {
  PatchRegistry._();

  /// The 7 v0.1.0 patch scripts (staged, not executed yet).
  static List<PatchScript> get scripts => PatchScript.catalogue;

  /// All approved roadmap features (v0.2.0–v2.2.0 + AI).
  static List<RoadmapFeature> get roadmap => Roadmap.all;

  /// Roadmap features for one version, e.g. `Roadmap.featuresFor('v0.2.0')`.
  static List<RoadmapFeature> featuresFor(String version) =>
      Roadmap.featuresFor(version);

  /// Number of roadmap features per version — used by tests to catch
  /// accidental drops when the roadmap is edited.
  static Map<String, int> get countsPerVersion {
    final map = <String, int>{};
    for (final f in Roadmap.all) {
      map.update(f.version, (v) => v + 1, ifAbsent: () => 1);
    }
    return map;
  }

  /// Finds a roadmap feature by id, or null when unknown.
  static RoadmapFeature? findById(String id) {
    for (final f in Roadmap.all) {
      if (f.id == id) return f;
    }
    return null;
  }
}
