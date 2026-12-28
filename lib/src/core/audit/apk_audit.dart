/// Static APK evidence, compatibility and six-layer Protection Map.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'apk_archive.dart';
import 'manifest_reader.dart';
import 'extended_audit.dart';

/// A score describes the strength of a static indicator, not exploitability.
class ProtectionLayer {
  const ProtectionLayer(this.name, this.score, this.evidence, this.advice);
  final String name;
  final int score;
  final List<String> evidence;
  final String advice;

  /// Unknown is never displayed as bypassed or safe.
  String get status => score > 0 ? 'Indikasi terdeteksi' : 'Belum terverifikasi';

  Map<String, Object> toJson() =>
      {'name': name, 'score': score, 'status': status, 'evidence': evidence,
       'advice': advice};
}

/// Result of static on-device/desktop audit.
class AuditReport {
  const AuditReport({
    required this.sha256, required this.fileName, required this.entries,
    required this.frameworks, required this.abis, required this.nativeLibs,
    required this.jsFiles, required this.dex, required this.layers,
    required this.warnings, required this.manifest, required this.risks,
    this.extended = const ExtendedAudit(),
  });
  final String sha256, fileName;
  final List<AuditEntry> entries;
  final List<String> frameworks, abis, nativeLibs, jsFiles, warnings, risks;
  final Map<String, Map<String, int>> dex;
  final List<ProtectionLayer> layers;
  final ManifestFacts? manifest;
  final ExtendedAudit extended;

  /// Explicit manifest configuration risk indicators (heuristic, not malware).
  int get riskScore => (risks.length * 25).clamp(0, 100).toInt();

  /// Checks declared SDK range plus packaged native ABI; runtime is untested.
  List<String> compatibility(int sdk, String abi) {
    final facts = manifest;
    final notes = <String>[];
    if (facts == null) {
      notes.add('Manifest belum terbaca; batas SDK tidak diketahui.');
    } else {
      if (facts.minSdk == null) notes.add('minSdk belum diketahui.');
      if (facts.minSdk != null && sdk < facts.minSdk!) {
        notes.add('API $sdk di bawah minSdk ${facts.minSdk}.');
      }
      if (facts.maxSdk != null && sdk > facts.maxSdk!) {
        notes.add('API $sdk di atas maxSdk ${facts.maxSdk}.');
      }
      if (facts.targetSdk == null) {
        notes.add('targetSdk belum diketahui.');
      } else if (sdk > facts.targetSdk!) {
        notes.add('API $sdk lebih baru dari targetSdk ${facts.targetSdk}; periksa perubahan perilaku Android.');
      }
    }
    if (abis.isNotEmpty && !abis.contains(abi)) {
      notes.add('ABI $abi tidak terlihat di library native APK; periksa split atau dukungan perangkat.');
    }
    if (notes.isEmpty) notes.add('Tidak ada konflik deklarasi yang terdeteksi.');
    notes.add('Hasil statis, bukan jaminan instalasi atau kompatibilitas runtime.');
    return notes;
  }

  /// Export only static facts, not extracted strings, credentials or raw code.
  Map<String, Object?> toJson() => {
    'file': fileName, 'sha256': sha256, 'entryCount': entries.length,
    'frameworks': frameworks, 'abis': abis, 'nativeLibraries': nativeLibs,
    'javascriptFiles': jsFiles, 'dexHeaders': dex, 'manifest': manifest?.toJson(),
    'riskScore': riskScore, 'riskIndicators': risks, 'warnings': warnings,
    'extended': extended.toJson(),
    'protectionLayers': layers.map((e) => e.toJson()).toList(),
    'limitations': 'Static indicators only; no bypass, signature validation, or runtime verification.',
  };
}

/// Static scanner suitable for an isolate. Never executes or extracts APKs.
class ApkAudit {
  static const _budget = 48 * 1024 * 1024;
  static const _markerBudget = 8 * 1024 * 1024;

  /// Analyze user-selected APK; reads only bounded manifest/DEX content.
  static Future<AuditReport> scan(String path) async {
    final file = File(path);
    final initial = await file.stat();
    final hash = (await sha256.bind(file.openRead()).first).toString();
    final zip = ApkArchive.open(path);
    try {
      final names = zip.entries.where((e) => !e.isDirectory).map((e) => e.name).toList();
      final lower = names.map((e) => e.toLowerCase()).toList();
      final libs = names.where((n) => RegExp(r'^lib/[^/]+/[^/]+\.so$').hasMatch(n)).toList();
      final abis = libs.map((n) => n.split('/')[1]).toSet().toList()..sort();
      final frameworks = <String>[
        if (lower.any((n) => n.endsWith('/libflutter.so') || n.startsWith('assets/flutter_assets/'))) 'Flutter',
        if (lower.any((n) => n.endsWith('/libreactnative.so') || n.endsWith('index.android.bundle'))) 'React Native',
        if (lower.any((n) => n.endsWith('/libunity.so') || n.endsWith('/libil2cpp.so'))) 'Unity',
        if (lower.any((n) => n.endsWith('/libmonodroid.so'))) 'Xamarin / .NET Android',
        if (lower.any((n) => n.endsWith('/libue4.so') || n.endsWith('/libunreal.so'))) 'Unreal Engine',
      ];
      final scripts = names.where((n) => n.toLowerCase().endsWith('.js') ||
          n.endsWith('.jsbundle') || n.endsWith('index.android.bundle')).toList();
      final evidence = List.generate(6, (_) => <String>{});
      final warnings = <String>[];
      final dex = <String, Map<String, int>>{};
      ManifestFacts? manifest;
      final packerMarkers = ['libjiagu', 'libsecmain', 'libdexprotector', 'libbangcle'];
      for (final marker in packerMarkers) {
        if (lower.any((n) => n.startsWith('lib/') && n.contains(marker))) {
          evidence[0].add('Nama library cocok dengan indikator $marker.');
        }
      }
      if (libs.isNotEmpty) evidence[4].add('${libs.length} library native tersedia; fungsi pemeriksaan belum dianalisis.');
      if (lower.any((n) => n.endsWith('mapping.txt'))) {
        evidence[1].add('File mapping ditemukan; tidak membuktikan tingkat obfuscation.');
      }
      // Fixed, public SDK/class markers; do not return arbitrary strings.
      const markerGroups = <int, Map<String, String>>{
        2: {'isDebuggerConnected': 'Referensi API deteksi debugger',
            'RootBeer': 'Referensi library RootBeer',
            'GET_SIGNING_CERTIFICATES': 'Referensi konstanta informasi signing'},
        3: {'CertificatePinner': 'Referensi OkHttp CertificatePinner',
            'TrustKit': 'Referensi TrustKit'},
        5: {'IntegrityManager': 'Referensi Play Integrity',
            'SafetyNetClient': 'Referensi SafetyNet'},
      };
      var total = 0;
      for (final entry in zip.entries) {
        final isManifest = entry.name == 'AndroidManifest.xml';
        final isDex = RegExp(r'^classes(?:[0-9]+)?\.dex$').hasMatch(entry.name);
        if (!isManifest && !isDex) continue;
        if (entry.size > _markerBudget || total + entry.size > _budget) {
          warnings.add('${entry.name}: dilewati karena batas ukuran analisis.');
          continue;
        }
        try {
          total += entry.size;
          final bytes = zip.read(entry, limit: _markerBudget);
          if (isManifest) {
            manifest = ManifestReader.read(bytes);
          } else {
            final header = _dexHeader(bytes);
            if (header == null) {
              warnings.add('${entry.name}: header DEX tidak valid atau belum didukung.');
              continue;
            }
            dex[entry.name] = header;
            final text = latin1.decode(bytes);
            for (final group in markerGroups.entries) {
              for (final marker in group.value.entries) {
                if (text.contains(marker.key)) {
                  evidence[group.key].add('${marker.value} (${entry.name}).');
                }
              }
            }
          }
        } on FormatException catch (e) {
          warnings.add('${entry.name}: ${e.message}');
        }
      }
      if (manifest == null) warnings.add('Metadata manifest tidak tersedia.');
      final risks = <String>[
        if (manifest?.debuggable == true) 'Manifest mengizinkan debugger.',
        if (manifest?.cleartext == true) 'Manifest mengizinkan cleartext traffic.',
        if (manifest?.allowBackup == true) 'Manifest mengizinkan backup data.',
        if (manifest?.permissions.contains('android.permission.REQUEST_INSTALL_PACKAGES') == true)
          'APK meminta permission instalasi paket.',
      ];
      const titles = ['Packer', 'Obfuscation', 'Anti-check', 'SSL pinning',
        'Native checks', 'Play Integrity / SafetyNet'];
      const advice = [
        'Verifikasi konfigurasi build dan dokumentasi vendor pada source app sendiri.',
        'Gunakan mapping ProGuard/R8 milik project untuk menilai keterbacaan.',
        'Uji variasi konfigurasi debug pada build app sendiri; jangan ubah kontrol produksi.',
        'Gunakan endpoint dan sertifikat test resmi untuk pengujian aplikasi sendiri.',
        'Periksa simbol/debug build library sendiri; keberadaan .so bukan bukti check aktif.',
        'Validasi integrasi dan respons backend di environment test; client saja tidak cukup.',
      ];
      final layers = List.generate(titles.length, (i) => ProtectionLayer(
        titles[i], evidence[i].isEmpty ? 0 : (i == 1 || i == 4 ? 25 : 60),
        evidence[i].toList(), advice[i],
      ));
      final extended = ExtendedAuditReader.read(zip);
      final finalStat = await file.stat();
      if (initial.size != finalStat.size || initial.modified != finalStat.modified) {
        throw StateError('APK changed during analysis');
      }
      return AuditReport(sha256: hash, fileName: file.uri.pathSegments.last,
        entries: zip.entries, frameworks: frameworks, abis: abis,
        nativeLibs: libs, jsFiles: scripts, dex: dex, layers: layers,
        warnings: warnings, manifest: manifest, risks: risks, extended: extended);
    } finally {
      zip.close();
    }
  }

  static Map<String, int>? _dexHeader(Uint8List bytes) {
    if (bytes.length < 112 || latin1.decode(bytes.sublist(0, 4)) != 'dex\n' ||
        bytes[7] != 0) return null;
    final d = ByteData.sublistView(bytes);
    int at(int offset) => d.getUint32(offset, Endian.little);
    if (at(32) != bytes.length || at(36) != 112 || at(40) != 0x12345678) return null;
    return {'strings': at(56), 'types': at(64), 'methods': at(88), 'classes': at(96)};
  }
}

/// Metadata-level comparison; CRC and size identify likely changed entries.
class ApkDiff {
  const ApkDiff(this.added, this.removed, this.changed);
  final List<String> added, removed, changed;

  /// Compare entry paths, size and CRC; does not assert authenticity.
  static ApkDiff between(List<AuditEntry> before, List<AuditEntry> after) {
    final a = {for (final e in before.where((e) => !e.isDirectory)) e.name: e};
    final b = {for (final e in after.where((e) => !e.isDirectory)) e.name: e};
    return ApkDiff(
      b.keys.where((n) => !a.containsKey(n)).toList()..sort(),
      a.keys.where((n) => !b.containsKey(n)).toList()..sort(),
      b.keys.where((n) => a.containsKey(n) &&
          (a[n]!.crc != b[n]!.crc || a[n]!.size != b[n]!.size)).toList()..sort(),
    );
  }

  /// Index another APK without decompressing files.
  static ApkDiff compareFiles((String, String) paths) {
    final a = ApkArchive.open(paths.$1);
    try {
      final b = ApkArchive.open(paths.$2);
      try { return between(a.entries, b.entries); } finally { b.close(); }
    } finally { a.close(); }
  }
}
