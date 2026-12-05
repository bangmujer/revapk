/// A patch script shipped with RevAPK.
///
/// v0.1.0: scripts are *staged* — the user picks them and they are recorded
/// in the project history. Full smali execution lands in v0.2.0, so no
/// script here claims to have modified an APK yet.
enum PatchTarget { smali, layout, manifest, dex, resources }

extension PatchTargetLabel on PatchTarget {
  String get label {
    switch (this) {
      case PatchTarget.smali:
        return 'smali';
      case PatchTarget.layout:
        return 'layout';
      case PatchTarget.manifest:
        return 'manifest';
      case PatchTarget.dex:
        return 'dex';
      case PatchTarget.resources:
        return 'resources';
    }
  }
}

enum PatchRisk { low, medium, high }

extension PatchRiskLabel on PatchRisk {
  String get label {
    switch (this) {
      case PatchRisk.low:
        return 'Rendah';
      case PatchRisk.medium:
        return 'Sedang';
      case PatchRisk.high:
        return 'Tinggi';
    }
  }
}

class PatchScript {
  const PatchScript({
    required this.id,
    required this.name,
    required this.description,
    required this.target,
    required this.risk,
    this.enabled = false,
  });

  final String id;
  final String name;
  final String description;
  final PatchTarget target;
  final PatchRisk risk;
  final bool enabled;

  PatchScript copyWith({bool? enabled}) => PatchScript(
        id: id,
        name: name,
        description: description,
        target: target,
        risk: risk,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
      };

  /// v1 script catalogue — ad removal + tracker removal.
  static const List<PatchScript> catalogue = [
    PatchScript(
      id: 'admob',
      name: 'Hapus Iklan AdMob',
      description:
          'NOP-kan pemanggilan loadAd/showAd Google Mobile Ads di smali dan hapus meta-data AdMob App ID dari manifest.',
      target: PatchTarget.smali,
      risk: PatchRisk.medium,
    ),
    PatchScript(
      id: 'unity',
      name: 'Hapus Iklan Unity Ads',
      description:
          'Nonaktifkan inisialisasi UnityAds dan pemanggilan show iklan reward/interstitial di smali.',
      target: PatchTarget.smali,
      risk: PatchRisk.medium,
    ),
    PatchScript(
      id: 'applovin',
      name: 'Hapus Iklan AppLovin',
      description:
          'Nonaktifkan AppLovin SDK (Max) — blokir load iklan banner/interstitial/rewarded.',
      target: PatchTarget.smali,
      risk: PatchRisk.medium,
    ),
    PatchScript(
      id: 'facebook-ads',
      name: 'Hapus Iklan Facebook Audience',
      description:
          'Nonaktifkan Facebook Audience Network — AdView dan pemanggilan loadAd di smali.',
      target: PatchTarget.smali,
      risk: PatchRisk.medium,
    ),
    PatchScript(
      id: 'empty-ad-layout',
      name: 'Kosongkan Layout Iklan',
      description:
          'Kosongkan isi layout XML yang berisi AdView / banner iklan, sehingga slot iklan tidak lagi dirender.',
      target: PatchTarget.layout,
      risk: PatchRisk.low,
    ),
    PatchScript(
      id: 'remove-ad-id',
      name: 'Hapus Permission AD_ID',
      description:
          'Hapus permission com.google.android.gms.permission.AD_ID dari manifest.',
      target: PatchTarget.manifest,
      risk: PatchRisk.low,
    ),
    PatchScript(
      id: 'remove-trackers',
      name: 'Hapus Tracker / Analytics',
      description:
          'Nonaktifkan pemanggilan SDK analytics & tracker umum (Firebase Analytics, Crashlytics, dsb.) di smali.',
      target: PatchTarget.smali,
      risk: PatchRisk.high,
    ),
  ];
}
