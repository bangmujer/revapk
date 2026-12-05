import 'package:flutter_test/flutter_test.dart';

import 'package:revapk/src/features/patches/patch_registry.dart';

void main() {
  group('PatchRegistry', () {
    test('v0.1.0 ships 7 staged scripts', () {
      expect(PatchRegistry.scripts.length, 7);
      expect(
        PatchRegistry.scripts.map((s) => s.id),
        containsAll([
          'admob',
          'unity',
          'applovin',
          'facebook-ads',
          'empty-ad-layout',
          'remove-ad-id',
          'remove-trackers',
        ]),
      );
    });

    test('roadmap counts per version match the approved scope', () {
      final counts = PatchRegistry.countsPerVersion;
      expect(counts['v0.2.0'], 16); // items 1-15 + SDK Compatibility Patcher
      expect(counts['v0.3.0'], 15); // items 16-29 + AI Porting Assistant
      expect(counts['v0.4.0'], 17); // items 30-44 + AI Full Decompile + UI Injector
      expect(counts['v0.5.0'], 13); // items 45-57
      expect(counts['v0.6.0'], 11); // items 58-65 + Crypto Finder + Secret Finder + JS Multi-Layer Decoder
      expect(counts['v0.7.0'], 25); // items 66-70 + AI-1..AI-20
      expect(counts['v0.8.0'], 10); // AI-33..39 + Structure Mapper + AI-42 + AI-43
      expect(counts['v0.9.0'], 5); // items 71-75
      expect(counts['v1.0.0'], 12); // items 76-85 + AI-40/41
      expect(counts['v1.1.0'], 8); // items 86-90 + DexProtector/Bangcle/generic packer
      expect(counts['v2.0.0'], 5); // items 91-95
      expect(counts['v2.1.0'], 10); // items 96-105
      expect(counts['v2.2.0'], 3); // Protection Map + Bypass Chain + per-layer UI
      expect(PatchRegistry.roadmap.length, 150);
    });

    test('findById resolves known features', () {
      expect(PatchRegistry.findById('secret-finder')?.version, 'v0.6.0');
      expect(PatchRegistry.findById('ai-42')?.version, 'v0.8.0');
      expect(PatchRegistry.findById('nope'), isNull);
    });
  });
}
