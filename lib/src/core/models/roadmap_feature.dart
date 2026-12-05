/// Fitur yang DISETUJUI Ruslim sebagai scope v0.2.0–v0.9.0.
///
/// Dicatat di sini supaya tampil di app sebagai "Segera hadir" per versi
/// dan di dokumen (FEATURES.md, CHANGELOG.md, README.md). Bukan bagian
/// dari eksekusi v0.1.0 — jangan klaim sudah jalan.
/// Roadmap: v0.2.0 = 1–15, v0.3.0 = 16–29, v0.4.0 = 30–44,
/// v0.5.0 = 45–57, v0.6.0 = 58–65 + Crypto Finder,
/// v0.7.0 = 66–70 + AI-1..AI-20, v0.8.0 = AI-33..AI-39 + AI Structure
/// Mapper, v0.9.0 = 71–75. Semua disetujui, tidak ada yang dicoret.
enum RoadmapCategory { patch, reverse, tools, ai }

extension RoadmapCategoryLabel on RoadmapCategory {
  String get label {
    switch (this) {
      case RoadmapCategory.patch:
        return 'Patch';
      case RoadmapCategory.reverse:
        return 'Reverse';
      case RoadmapCategory.tools:
        return 'Tools';
      case RoadmapCategory.ai:
        return 'AI';
    }
  }
}

class RoadmapFeature {
  const RoadmapFeature({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.version,
  });

  final String id;
  final String name;
  final String description;
  final RoadmapCategory category;
  final String version;
}

class RoadmapSection {
  const RoadmapSection(this.title, this.features);

  final String title;
  final List<RoadmapFeature> features;
}

/// All approved roadmap sections, in version order.
class Roadmap {
  Roadmap._();

  static const List<RoadmapFeature> v020 = [
    RoadmapFeature(id: 'no-root-check', name: 'Hapus cek root / emulator / debug', description: 'Nonaktifkan deteksi root, emulator, dan debugger di smali/native.', category: RoadmapCategory.patch, version: 'v0.2.0'),
    RoadmapFeature(id: 'no-ssl-pinning', name: 'Hapus SSL pinning', description: 'Lepas certificate pinning untuk testing app sendiri (MITM di perangkat sendiri).', category: RoadmapCategory.patch, version: 'v0.2.0'),
    RoadmapFeature(id: 'no-flag-secure', name: 'Hapus FLAG_SECURE', description: 'Izinkan screenshot & screen recording di app yang memblokirnya.', category: RoadmapCategory.patch, version: 'v0.2.0'),
    RoadmapFeature(id: 'no-forced-update', name: 'Hapus forced update / cek versi', description: 'Nonaktifkan pemaksaan update dan pengecekan versi minimum.', category: RoadmapCategory.patch, version: 'v0.2.0'),
    RoadmapFeature(id: 'no-splash-reward', name: 'Hapus splash + iklan video reward trigger', description: 'Lewati splash screen dan pemicu iklan video reward.', category: RoadmapCategory.patch, version: 'v0.2.0'),
    RoadmapFeature(id: 'dex-to-java', name: 'Dex ke Java via jadx', description: 'Decompile classes.dex menjadi source Java yang bisa dibaca (via VPS — jadx butuh Java).', category: RoadmapCategory.reverse, version: 'v0.2.0'),
    RoadmapFeature(id: 'find-secrets', name: 'Cari secret (API key / URL / token)', description: 'Pindai strings & resource untuk menemukan API key, URL, dan token.', category: RoadmapCategory.reverse, version: 'v0.2.0'),
    RoadmapFeature(id: 'method-api-map', name: 'Peta panggilan method → API', description: 'Petakan method apa memanggil endpoint API apa, dari analisis smali.', category: RoadmapCategory.reverse, version: 'v0.2.0'),
    RoadmapFeature(id: 'perm-sdk-libs', name: 'Lihat permission + SDK + library', description: 'Daftar permission, SDK, dan library yang dipakai APK.', category: RoadmapCategory.reverse, version: 'v0.2.0'),
    RoadmapFeature(id: 'clone-app', name: 'Clone app (ganti package + resign)', description: 'Duplikat APK dengan package name baru lalu sign ulang.', category: RoadmapCategory.tools, version: 'v0.2.0'),
    RoadmapFeature(id: 'manifest-editor', name: 'Edit Manifest GUI', description: 'Ubah AndroidManifest lewat form: permission, activity, meta-data.', category: RoadmapCategory.tools, version: 'v0.2.0'),
    RoadmapFeature(id: 'slim-apk', name: 'Slim APK', description: 'Perkecil APK: hapus bahasa, density (dpi), dan arch yang tidak dipakai.', category: RoadmapCategory.tools, version: 'v0.2.0'),
    RoadmapFeature(id: 'merge-split-aab', name: 'Gabung split APK + convert AAB ke APK', description: 'Gabung APK split (base + config) jadi satu APK; konversi AAB ke APK.', category: RoadmapCategory.tools, version: 'v0.2.0'),
    RoadmapFeature(id: 'extract-installed', name: 'Extract APK dari app terinstall', description: 'Ambil file APK dari aplikasi yang sudah terinstall di HP.', category: RoadmapCategory.tools, version: 'v0.2.0'),
    RoadmapFeature(id: 'diff-apk-base-url', name: 'Diff 2 APK + ganti base URL API', description: 'Bandingkan dua APK (file & isi berubah apa saja) dan ganti base URL API.', category: RoadmapCategory.tools, version: 'v0.2.0'),
    RoadmapFeature(id: 'sdk-compat-patcher', name: 'SDK Compatibility Patcher', description: 'Ubah minSdkVersion/targetSdkVersion/maxSdkVersion di AndroidManifest (tampilkan asli vs baru), cek ABI native lib + permission antar versi Android, warning kalau targetSdk naik. AI deteksi kenapa app tidak bisa install + sarankan nilai SDK aman + terapkan + rebuild + smoke test. UI pilih "Target Android", sebelum/sesudah, backup asli otomatis. Batas: ubah SDK tidak menjamin app jalan sempurna.', category: RoadmapCategory.tools, version: 'v0.2.0'),
  ];

  static const List<RoadmapFeature> v030 = [
    RoadmapFeature(id: 'smali-editor', name: 'Editor smali built-in + cari/ganti massal', description: 'Edit smali langsung di app, dengan cari/ganti massal.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'edit-resources', name: 'Edit resource langsung', description: 'Ubah strings, warna, gambar, dan layout langsung.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'frida-hook', name: 'Frida hook live (butuh root)', description: 'Hook method secara live dengan Frida di HP yang sudah root.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'logcat-crash', name: 'Logcat + analisa crash', description: 'Baca logcat dan analisa penyebab crash app.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'security-scanner', name: 'Scanner keamanan + skor risiko', description: 'Pindai APK dan beri skor risiko keamanan.', category: RoadmapCategory.reverse, version: 'v0.3.0'),
    RoadmapFeature(id: 'view-so', name: 'Lihat file .so native', description: 'Jelajahi library native (.so) di dalam APK.', category: RoadmapCategory.reverse, version: 'v0.3.0'),
    RoadmapFeature(id: 'js-bridge-deeplink', name: 'Cari JS bridge WebView + deep link', description: 'Temukan JS bridge WebView dan deep link yang didaftarkan app.', category: RoadmapCategory.reverse, version: 'v0.3.0'),
    RoadmapFeature(id: 'keystore-manager', name: 'Keystore manager', description: 'Sign v1/v2/v3/v4 + cek signature APK.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'batch-patch', name: 'Batch patch banyak APK', description: 'Terapkan patch yang sama ke banyak APK sekaligus.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'saved-projects', name: 'Project tersimpan', description: 'Simpan project decompile dan lanjutkan nanti.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'custom-scripts', name: 'Script custom user', description: 'Tulis dan jalankan script patch buatan sendiri.', category: RoadmapCategory.patch, version: 'v0.3.0'),
    RoadmapFeature(id: 'ai-explain-smali', name: 'AI jelasin kode smali/Java + saran patch', description: 'AI menjelaskan kode dan menyarankan patch yang cocok.', category: RoadmapCategory.ai, version: 'v0.3.0'),
    RoadmapFeature(id: 'vps-queue', name: 'VPS queue APK gede + notif selesai', description: 'Antrekan VPS untuk APK besar, dengan notifikasi saat selesai.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'export-report', name: 'Export laporan HTML/PDF', description: 'Ekspor hasil analisa dan patch sebagai laporan.', category: RoadmapCategory.tools, version: 'v0.3.0'),
    RoadmapFeature(id: 'ai-porting', name: 'AI Porting Assistant', description: 'Kalau app tidak support di target (versi Android, ABI arm/arm64/x86, ukuran layar), AI deteksi penyebabnya, porting otomatis (ubah SDK, tambah/hapus ABI, sesuaikan resource/density, patch API yang tidak ada di target), rebuild + tes. Batas: port Android APK jadi iOS IPA TIDAK bisa otomatis.', category: RoadmapCategory.ai, version: 'v0.3.0'),
  ];

  static const List<RoadmapFeature> v040 = [
    RoadmapFeature(id: 'so-to-c', name: 'Decompile .so ke pseudo-C via VPS (Ghidra)', description: 'Decompile library native ke pseudo-C lewat Ghidra di VPS.', category: RoadmapCategory.reverse, version: 'v0.4.0'),
    RoadmapFeature(id: 'deobfuscate-mapping', name: 'Deobfuscate mapping.txt ProGuard/R8', description: 'Kembalikan nama asli dari mapping ProGuard/R8.', category: RoadmapCategory.reverse, version: 'v0.4.0'),
    RoadmapFeature(id: 'ai-rename-obfuscated', name: 'AI rename class obfuscated', description: 'AI memberi nama bermakna untuk class yang ter-obfuscate.', category: RoadmapCategory.ai, version: 'v0.4.0'),
    RoadmapFeature(id: 'original-vs-mod', name: 'Cek APK asli vs modifikasi', description: 'Bandingkan cert + hash dengan Play Store.', category: RoadmapCategory.reverse, version: 'v0.4.0'),
    RoadmapFeature(id: 'malware-scan', name: 'Scan malware VirusTotal + SDK mencurigakan', description: 'Cek APK ke VirusTotal dan tandai SDK mencurigakan.', category: RoadmapCategory.reverse, version: 'v0.4.0'),
    RoadmapFeature(id: 'dynamic-sandbox', name: 'Dynamic sandbox emulator', description: 'Jalankan APK di sandbox emulator dan amati perilakunya.', category: RoadmapCategory.tools, version: 'v0.4.0'),
    RoadmapFeature(id: 'install-apkm', name: 'Install APKM / XAPK / split', description: 'Install paket APKM, XAPK, dan APK split.', category: RoadmapCategory.tools, version: 'v0.4.0'),
    RoadmapFeature(id: 'downgrade-app', name: 'Downgrade app', description: 'Turunkan versi app ke versi lama.', category: RoadmapCategory.tools, version: 'v0.4.0'),
    RoadmapFeature(id: 'backup-app-data', name: 'Backup app + data (root)', description: 'Backup aplikasi beserta datanya (butuh root).', category: RoadmapCategory.tools, version: 'v0.4.0'),
    RoadmapFeature(id: 'extract-game-assets', name: 'Extract asset game Unity / Unreal', description: 'Ekstrak asset dari game Unity dan Unreal.', category: RoadmapCategory.reverse, version: 'v0.4.0'),
    RoadmapFeature(id: 'dump-il2cpp', name: 'Dump il2cpp metadata', description: 'Dump metadata il2cpp dari game Unity.', category: RoadmapCategory.reverse, version: 'v0.4.0'),
    RoadmapFeature(id: 'patch-theme', name: 'Patch tema', description: 'Patch dark mode, font, dan icon pack.', category: RoadmapCategory.patch, version: 'v0.4.0'),
    RoadmapFeature(id: 'translate-strings', name: 'Translate strings otomatis', description: 'Terjemahkan strings app secara otomatis.', category: RoadmapCategory.tools, version: 'v0.4.0'),
    RoadmapFeature(id: 'cloud-script-store', name: 'Cloud script store komunitas + rating', description: 'Toko script komunitas dengan rating.', category: RoadmapCategory.tools, version: 'v0.4.0'),
    RoadmapFeature(id: 'pc-companion', name: 'Mode PC companion via WiFi / Tailscale', description: 'Kendalikan RevAPK dari PC lewat WiFi atau Tailscale.', category: RoadmapCategory.tools, version: 'v0.4.0'),
    RoadmapFeature(id: 'ai-full-decompile', name: 'AI Full Decompile/Recompile', description: 'Satu tombol "Decompile Semua" + "Recompile Semua" — AI kerjakan seluruh proses decompile (resource + smali + manifest + asset) sampai recompile + sign, tanpa langkah manual, dengan progress + log per tahap. Batas: port Android APK jadi iOS IPA TIDAK bisa otomatis.', category: RoadmapCategory.ai, version: 'v0.4.0'),
    RoadmapFeature(id: 'ui-injector', name: 'UI Injector / Theme Injector', description: 'Inject ganti tampilan app: navbar, sidebar/drawer, toolbar, warna primer/aksen, background, font, radius sudut, dark/light paksa, transparansi, blur — via edit layout XML + colors.xml + styles.xml + drawable atau inject overlay resource. Preview sebelum/sesudah, preset tema (Dark Elegan, Glass, Neon, Minimal) + custom tema. AI sarankan kombinasi warna/font + deteksi layout + generate tema otomatis. Backup + revert 1 ketuk, smoke test setelah inject.', category: RoadmapCategory.tools, version: 'v0.4.0'),
  ];

  static const List<RoadmapFeature> v050 = [
    RoadmapFeature(id: 'detect-framework', name: 'Deteksi framework + decompile khusus', description: 'Kenali Flutter / React Native / Xamarin / Unity lalu decompile sesuai framework.', category: RoadmapCategory.reverse, version: 'v0.5.0'),
    RoadmapFeature(id: 'revanced-presets', name: 'Patch preset ala ReVanced per app populer', description: 'Preset patch siap pakai untuk app populer.', category: RoadmapCategory.patch, version: 'v0.5.0'),
    RoadmapFeature(id: 'rebuild-gradle', name: 'Rebuild jadi project Gradle dari APK', description: 'Hasilkan project Gradle dari APK yang di-decompile.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'mitm-proxy', name: 'MITM proxy built-in', description: 'Proxy MITM di dalam app untuk mengintip traffic.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'sqlite-prefs', name: 'Lihat/edit SQLite + SharedPreferences (root)', description: 'Buka database dan preferensi app (butuh root).', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'app-data-explorer', name: 'File explorer data app + OBB', description: 'Jelajahi data app dan file OBB.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'lsposed-generator', name: 'Generator modul LSPosed / Xposed', description: 'Hasilkan modul LSPosed/Xposed dari patch.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'smali-diff', name: 'Smali diff visual', description: 'Bandingkan smali sebelum/sesudah secara visual.', category: RoadmapCategory.reverse, version: 'v0.5.0'),
    RoadmapFeature(id: 'multidex-merge-split', name: 'Gabung/pisah multi-dex', description: 'Gabung atau pisah file DEX.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'patch-profiles', name: 'Simpan patch jadi profil', description: 'Simpan patch sebagai profil dan re-apply ke APK update.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'apk-update-check', name: 'Cek update APK + notif patch gagal', description: 'Beri tahu saat ada update APK dan saat patch gagal diterapkan.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'github-script-versioning', name: 'Integrasi GitHub versioning script', description: 'Simpan dan versikan script di GitHub.', category: RoadmapCategory.tools, version: 'v0.5.0'),
    RoadmapFeature(id: 'share-project-link', name: 'Share project decompile via link', description: 'Bagikan project decompile lewat link.', category: RoadmapCategory.tools, version: 'v0.5.0'),
  ];

  static const List<RoadmapFeature> v060 = [
    RoadmapFeature(id: 'auto-decode-string', name: 'Auto-decode string', description: 'Kenali Base64/Base64URL/Base32/Hex/URL/HTML entity/Unicode/JWT/ROT13/quoted-printable/gzip-base64/double-encode + decode massal + label tipe + rantai decode + tap-to-decode di viewer.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'break-string-encryption', name: 'Bongkar string encryption smali', description: 'Cari method decrypt di smali lalu jalankan untuk membuka string ter-encode.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'decode-encoded-assets', name: 'Decode asset ter-encode', description: 'Decode asset di dalam APK yang ter-encode.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'protobuf-decoder', name: 'Protobuf decoder', description: 'Decode data protobuf dan tampilkan field-nya.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'decode-network', name: 'Decode request/response network otomatis', description: 'Decode request dan response network secara otomatis.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'api-key-patterns', name: 'Cari pola API key', description: 'Cari pola API key AWS / Firebase / Google / Stripe / dll.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'export-decode-csv', name: 'Export string decode ke CSV/TXT', description: 'Ekspor hasil decode string ke CSV atau TXT.', category: RoadmapCategory.tools, version: 'v0.6.0'),
    RoadmapFeature(id: 'highlight-suspicious', name: 'Highlight string mencurigakan', description: 'Tandai string mencurigakan: URL, IP, token.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'crypto-finder', name: 'Crypto Finder', description: 'Cari kode pembuat HMAC (Mac.getInstance HmacSHA256/512, SecretKeySpec), hash (MessageDigest), enkripsi (Cipher AES/RSA/DES), signature (Signature.getInstance), JWT sign, OAuth/API request signing; tampilkan method + algoritma + key + input yang di-sign.', category: RoadmapCategory.ai, version: 'v0.6.0'),
    RoadmapFeature(id: 'secret-finder', name: 'Secret Finder (penguat item 7 + 63 + 67)', description: 'Scan strings/smali/resources/assets/.so cari salt key, API key (AIza/AKIA/sk-/ghp_/xox-/dll), secret key, token (Bearer/JWT), password, private key, AWS/Firebase/Stripe/Google — tampilkan file + baris + nilai ter-mask + tipe + confidence. AI kenali pola di luar regex, jelasin key buat apa + bahaya bocor + saran rotasi/hapus. Export CSV/TXT + highlight di viewer. Hanya untuk analisa app sendiri / audit.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
    RoadmapFeature(id: 'js-multilayer-decoder', name: 'JS Multi-Layer Decoder', description: 'Cari semua file JS di APK (assets, res, WebView, React Native bundle), tampilkan daftar + ukuran + lokasi. Decode berlapis otomatis (Base64/Hex/URL/Unicode/eval/packer JS) rekursif sampai kode asli, tampilkan rantai decode per lapis + kode hasil per lapis. AI baca JS hasil decode, jelasin fungsi tiap bagian Bahasa Indonesia, cari API key/URL/token/HMAC, eval/WASM, secret. Script bisa lakukan hal yang sama tanpa AI. Batas: Hermes bytecode perlu langkah khusus.', category: RoadmapCategory.reverse, version: 'v0.6.0'),
  ];

  static const List<RoadmapFeature> v070 = [
    RoadmapFeature(id: 'replay-signing', name: 'Replay signing', description: 'Reproduce signature pakai key yang ketemu.', category: RoadmapCategory.tools, version: 'v0.7.0'),
    RoadmapFeature(id: 'hardcoded-secrets', name: 'Cari hardcoded secret key / password', description: 'Cari secret key dan password yang di-hardcode di app.', category: RoadmapCategory.reverse, version: 'v0.7.0'),
    RoadmapFeature(id: 'cert-pinning-finder', name: 'Cari cert pinning (pin SHA-256)', description: 'Temukan pin SHA-256 certificate pinning di app.', category: RoadmapCategory.reverse, version: 'v0.7.0'),
    RoadmapFeature(id: 'custom-crypto-finder', name: 'Cari custom crypto', description: 'Temukan crypto buatan sendiri: loop XOR, RC4 manual.', category: RoadmapCategory.reverse, version: 'v0.7.0'),
    RoadmapFeature(id: 'crypto-flow-viz', name: 'Visualisasi alur crypto', description: 'Visualisasi alur crypto: input → hash/HMAC → output.', category: RoadmapCategory.reverse, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-1', name: 'AI-1 Auto-label komponen', description: 'AI memberi label otomatis pada komponen APK.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-2', name: 'AI-2 Deteksi framework + SDK', description: 'AI mendeteksi framework dan SDK yang dipakai.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-3', name: 'AI-3 Deteksi iklan & tracker + penjelasan', description: 'AI mendeteksi iklan dan tracker beserta penjelasannya.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-4', name: 'AI-4 Deteksi crypto', description: 'AI mendeteksi pemakaian crypto di app.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-5', name: 'AI-5 Deteksi encoding + confidence', description: 'AI mendeteksi tipe encoding beserta confidence-nya.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-6', name: 'AI-6 Skor risiko 0–100', description: 'AI memberi skor risiko APK 0–100.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-7', name: 'AI-7 Jelaskan smali Bahasa Indonesia', description: 'AI menjelaskan kode smali dalam Bahasa Indonesia.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-8', name: 'AI-8 Rename obfuscated', description: 'AI memberi nama bermakna untuk class obfuscated.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-9', name: 'AI-9 Ringkas class', description: 'AI meringkas isi tiap class.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-10', name: 'AI-10 Call graph + alur', description: 'AI membangun call graph dan alur eksekusi.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-11', name: 'AI-11 Decode semua string + jelasin', description: 'AI men-decode semua string dan menjelaskan isinya.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-12', name: 'AI-12 Bongkar string encryption', description: 'AI membongkar string yang ter-encrypt.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-13', name: 'AI-13 Decode JWT / protobuf / gzip + jelasin field', description: 'AI men-decode JWT, protobuf, dan gzip lalu menjelaskan field-nya.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-14', name: 'AI-14 Patch Advisor', description: 'AI menyarankan patch sesuai tujuan user.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-15', name: 'AI-15 Generate patch smali', description: 'AI menghasilkan patch smali.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-16', name: 'AI-16 Cek patch aman', description: 'AI memeriksa apakah patch aman diterapkan.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-17', name: 'AI-17 Auto-fix patch gagal', description: 'AI memperbaiki patch yang gagal secara otomatis.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-18', name: 'AI-18 Chat AI per APK + riwayat', description: 'Chat AI tentang APK tertentu, dengan riwayat.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-19', name: 'AI-19 Laporan 1 halaman export PDF/HTML', description: 'AI membuat laporan satu halaman, export PDF/HTML.', category: RoadmapCategory.ai, version: 'v0.7.0'),
    RoadmapFeature(id: 'ai-20', name: 'AI-20 Pengaturan AI', description: 'Pengaturan AI: provider, API key, mode hemat / via VPS. AI butuh API key atau via VPS — bukan on-device.', category: RoadmapCategory.ai, version: 'v0.7.0'),
  ];

  static const List<RoadmapFeature> v080 = [
    RoadmapFeature(id: 'ai-33', name: 'AI-33 AI debug rebuild', description: 'AI membaca log error rebuild dan memberi fix.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-34', name: 'AI-34 AI generate script Frida', description: 'AI menghasilkan script Frida dari kebutuhan user.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-35', name: 'AI-35 AI tutor reverse langkah-demi-langkah', description: 'AI membimbing reverse engineering langkah demi langkah.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-36', name: 'AI-36 AI prediksi kompatibilitas', description: 'AI memprediksi kompatibilitas patch dengan app target.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-37', name: 'AI-37 AI saran app alternatif open-source', description: 'AI menyarankan app alternatif open-source.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-38', name: 'AI-38 AI bikinin icon + nama clone', description: 'AI membuatkan icon dan nama untuk app clone.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-39', name: 'AI-39 AI rangkum changelog bahasa biasa', description: 'AI meringkas changelog dalam bahasa biasa.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-42', name: 'AI-42 AI Crash Fix Loop', description: 'AI baca logcat/stack trace crash, lokalisir ke file smali/method/baris penyebab, jelasin penyebab Bahasa Indonesia + tutor langkah fix, propose + terapkan patch otomatis, rebuild + reinstall + smoke test ulang; kalau masih error, baca log baru + coba fix berikutnya, loop sampai berhasil. Batas percobaan: max retry default 5x (pilihan 3/5/10 di Pengaturan AI); loop berhenti kalau sudah max + lapor semua percobaan gagal + saran manual. Mode konfirmasi: Auto, Tanya dulu (default), Tutor-only; default Tanya dulu untuk patch berisiko, Auto untuk fix rendah risiko. Backup APK asli selalu ada. Termasuk AI Log Reader (AI baca seluruh Terminal Log, tombol "AI Fix Error") + Fix History Tracker (riwayat fix per project + revert).', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-structure-mapper', name: 'AI Structure Mapper', description: 'AI tahu struktur app secara keseluruhan: peta package → class → method, Activity/Service/Receiver/Provider, resource, asset, native lib. Tap node mana pun untuk penjelasan detail Bahasa Indonesia (smali ini untuk apa, method ini ngapain, dipanggil dari mana, manggil apa). Jelasin alur end-to-end (misal MainActivity → Login → API), per-method, per-file, dan rangkuman per-package; generate dokumentasi struktur app.', category: RoadmapCategory.ai, version: 'v0.8.0'),
    RoadmapFeature(id: 'ai-43', name: 'AI-43 AI Agent Mode / AI Autonomous', description: 'User ketik tujuan pakai bahasa biasa ("hapus iklan + bypass root + decode semua string"), AI cari sendiri semua lokasi yang relevan di APK (smali, manifest, resource, crypto, string), kerjakan semua patch + decode + bypass berurutan, rebuild + smoke test + fix loop kalau crash, lapor hasil per langkah. Tools AI: search code, read file, patch, decode, test. Mode: Auto / Tanya dulu per langkah berisiko (default) / Tutor. Batas: max langkah + max retry, backup asli selalu ada.', category: RoadmapCategory.ai, version: 'v0.8.0'),
  ];

  static const List<RoadmapFeature> v090 = [
    RoadmapFeature(id: 'web-dashboard', name: 'Web dashboard RevAPK', description: 'Dashboard web untuk RevAPK.', category: RoadmapCategory.tools, version: 'v0.9.0'),
    RoadmapFeature(id: 'desktop-companion-cli', name: 'Desktop companion + CLI Termux/PC', description: 'Companion desktop dan CLI untuk Termux/PC.', category: RoadmapCategory.tools, version: 'v0.9.0'),
    RoadmapFeature(id: 'auto-patch-on-update', name: 'Auto-patch saat APK update', description: 'Patch diterapkan otomatis saat APK diperbarui.', category: RoadmapCategory.tools, version: 'v0.9.0'),
    RoadmapFeature(id: 'apk-library-manager', name: 'Library APK manager', description: 'Kelola koleksi APK dalam satu library.', category: RoadmapCategory.tools, version: 'v0.9.0'),
    RoadmapFeature(id: 'team-mode', name: 'Mode tim share + komentar', description: 'Kerja tim: share project dan komentar.', category: RoadmapCategory.tools, version: 'v0.9.0'),
  ];

  static const List<RoadmapFeature> v100 = [
    RoadmapFeature(id: 'auto-backup-restore', name: 'Auto-backup + restore 1 ketuk', description: 'Backup dan restore APK + patch dalam satu ketukan.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'one-tap-clean', name: 'One-tap "Bersihin APK ini"', description: 'AI memutuskan patch mana yang aman, lalu membersihkan APK dalam satu ketukan.', category: RoadmapCategory.ai, version: 'v1.0.0'),
    RoadmapFeature(id: 'smoke-test', name: 'Smoke test install + launch', description: 'Install APK hasil patch lalu jalankan dan cek apakah crash.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'deeplink-intent-tester', name: 'Deep link + intent tester', description: 'Uji deep link dan intent yang didaftarkan app.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'traffic-no-root', name: 'Tangkap traffic tanpa root (VPN service)', description: 'Tangkap traffic network tanpa root lewat VPN service.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'smali-debugger', name: 'Smali debugger breakpoint', description: 'Debug smali dengan breakpoint.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'ocr-media-extractor', name: 'OCR + media extractor', description: 'Ekstrak teks (OCR) dan media dari dalam APK.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'beginner-tutorial', name: 'Mode tutorial pemula', description: 'Mode panduan untuk pemula reverse engineering.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'community-ratings', name: 'Rating komunitas script/patch', description: 'Rating komunitas untuk script dan patch.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'cloud-backup-sync', name: 'Cloud backup project + sync antar HP', description: 'Backup project ke cloud dan sync antar HP.', category: RoadmapCategory.tools, version: 'v1.0.0'),
    RoadmapFeature(id: 'ai-40', name: 'AI-40 AI putusin backup', description: 'AI memutuskan apakah suatu patch berisiko atau tidak, dan apakah perlu backup.', category: RoadmapCategory.ai, version: 'v1.0.0'),
    RoadmapFeature(id: 'ai-41', name: 'AI-41 AI analisa smoke test', description: 'AI menganalisa hasil smoke test: kenapa crash, method mana penyebabnya.', category: RoadmapCategory.ai, version: 'v1.0.0'),
  ];

  static const List<RoadmapFeature> v110 = [
    RoadmapFeature(id: 'dump-dex-memory', name: 'Dump dex dari memori (unpacking packer)', description: 'Dump DEX dari memori untuk membuka APK yang di-packer. Butuh root.', category: RoadmapCategory.tools, version: 'v1.1.0'),
    RoadmapFeature(id: 'dexprotector-unpack', name: '86a DexProtector unpack (PRIORITAS)', description: 'Dex terenkripsi, di-decrypt pas runtime — dump via Frida hook DexFile / memory scan magic dex 035–039 setelah load, simpan dex asli.', category: RoadmapCategory.tools, version: 'v1.1.0'),
    RoadmapFeature(id: 'bangcle-unpack', name: '86b Bangcle unpack (PRIORITAS)', description: 'Hook lib native Bangcle, dump dex setelah di-unpack di memori.', category: RoadmapCategory.tools, version: 'v1.1.0'),
    RoadmapFeature(id: 'packer-detect', name: '86c Packer umum (PRIORITAS)', description: 'Deteksi packer (DexProtector/Bangcle/Arxan/jiagu/dll dari signature lib + manifest), pilih metode dump yang cocok, fallback memory scan. UI: tombol "Dump Dex (Packer)" — cek root + Frida server, launch app target, dump, daftar dex hasil dump langsung bisa di-decompile. Batas: butuh root + Frida, Android 8–14, tidak semua versi packer bisa dijamin, untuk analisa app sendiri / security research.', category: RoadmapCategory.tools, version: 'v1.1.0'),
    RoadmapFeature(id: 'frida-deep-hook', name: 'Frida deep hook semua method 1 class', description: 'Hook semua method dalam satu class sekaligus via Frida. Butuh root.', category: RoadmapCategory.tools, version: 'v1.1.0'),
    RoadmapFeature(id: 'native-hook-so', name: 'Native hook .so via Frida Interceptor', description: 'Hook fungsi native (.so) via Frida Interceptor. Butuh root.', category: RoadmapCategory.tools, version: 'v1.1.0'),
    RoadmapFeature(id: 'taint-tracking', name: 'Taint tracking (IMEI / lokasi → server)', description: 'Lacak aliran data sensitif (IMEI, lokasi) sampai ke server tujuan.', category: RoadmapCategory.reverse, version: 'v1.1.0'),
    RoadmapFeature(id: 'xref-cfg', name: 'XREF + control flow graph', description: 'Cross-reference dan control flow graph untuk tiap method.', category: RoadmapCategory.reverse, version: 'v1.1.0'),
  ];

  static const List<RoadmapFeature> v200 = [
    RoadmapFeature(id: 'api-monitoring-live', name: 'API monitoring live', description: 'Pantau pemanggilan API secara live saat app berjalan. Butuh root.', category: RoadmapCategory.tools, version: 'v2.0.0'),
    RoadmapFeature(id: 'memory-dump-heap', name: 'Memory dump + heap analysis', description: 'Dump memori dan analisa heap app yang berjalan. Butuh root.', category: RoadmapCategory.tools, version: 'v2.0.0'),
    RoadmapFeature(id: 'auto-unpack-deobfuscate', name: 'Unpack + deobfuscate otomatis', description: 'Unpack dan deobfuscate APK secara otomatis.', category: RoadmapCategory.tools, version: 'v2.0.0'),
    RoadmapFeature(id: 'symbolic-execution', name: 'Symbolic execution', description: 'Analisa symbolic execution untuk menelusuri jalur eksekusi.', category: RoadmapCategory.reverse, version: 'v2.0.0'),
    RoadmapFeature(id: 'bypass-anti-reverse', name: 'Bypass anti-reverse total sekali tap', description: 'Bypass seluruh proteksi anti-reverse dalam satu ketukan. Butuh root.', category: RoadmapCategory.tools, version: 'v2.0.0'),
  ];

  static const List<RoadmapFeature> v210 = [
    RoadmapFeature(id: 'dump-keystore-memory', name: 'Dump keystore/key dari memori', description: 'Dump keystore dan key dari memori app yang berjalan. Butuh root.', category: RoadmapCategory.tools, version: 'v2.1.0'),
    RoadmapFeature(id: 'hook-binder-ipc', name: 'Hook Binder IPC', description: 'Hook komunikasi Binder IPC antar proses.', category: RoadmapCategory.tools, version: 'v2.1.0'),
    RoadmapFeature(id: 'auto-fuzzing', name: 'Fuzzing otomatis', description: 'Fuzzing otomatis untuk mencari crash dan celah.', category: RoadmapCategory.tools, version: 'v2.1.0'),
    RoadmapFeature(id: 'replay-network', name: 'Replay network', description: 'Putar ulang traffic network yang terekam.', category: RoadmapCategory.tools, version: 'v2.1.0'),
    RoadmapFeature(id: 'decrypt-sqlcipher', name: 'Decrypt database SQLCipher kalau key ketemu', description: 'Buka database SQLCipher bila key-nya ditemukan.', category: RoadmapCategory.tools, version: 'v2.1.0'),
    RoadmapFeature(id: 'behavior-timeline-60s', name: 'Timeline perilaku app 60 detik pertama', description: 'Timeline perilaku app selama 60 detik pertama setelah launch.', category: RoadmapCategory.reverse, version: 'v2.1.0'),
    RoadmapFeature(id: 'compare-behavior-2-versions', name: 'Bandingin perilaku 2 versi app', description: 'Bandingkan perilaku dua versi app yang berbeda.', category: RoadmapCategory.reverse, version: 'v2.1.0'),
    RoadmapFeature(id: 'magisk-module-generator', name: 'Generator modul Magisk dari patch', description: 'Hasilkan modul Magisk dari patch yang dibuat.', category: RoadmapCategory.tools, version: 'v2.1.0'),
    RoadmapFeature(id: 'internal-sandbox', name: 'Sandbox internal (emulator mini)', description: 'Sandbox internal berupa emulator mini di dalam app.', category: RoadmapCategory.tools, version: 'v2.1.0'),
    RoadmapFeature(id: 'ai-vuln-finder', name: 'AI cari celah keamanan + skor', description: 'AI mencari celah keamanan dan memberi skor.', category: RoadmapCategory.ai, version: 'v2.1.0'),
  ];

  static const List<RoadmapFeature> v220 = [
    RoadmapFeature(id: 'protection-map', name: 'Protection Map — deteksi 6 lapisan proteksi', description: 'Scan APK + tampilkan peta lapisan proteksi: Layer 1 Packer (DexProtector/Bangcle/dll), Layer 2 Obfuscation (ProGuard/R8 + string encryption + control-flow), Layer 3 Anti-root/emulator/debug/tamper/signature, Layer 4 SSL pinning, Layer 5 Native check di .so, Layer 6 Server-side (Play Integrity/SafetyNet) + skor per lapisan + bukti (file/method yang ketemu).', category: RoadmapCategory.reverse, version: 'v2.2.0'),
    RoadmapFeature(id: 'bypass-chain', name: 'Bypass berantai (chain)', description: 'Lewati lapis demi lapis berurutan — dump dex dulu, baru deobfuscate, baru patch anti-check satu per satu, tes setelah tiap lapis, AI bantu urutan + jelasin tiap lapis. Kalau 1 lapis gagal, AI kasih alternatif metode + lanjut ke lapis berikutnya yang bisa.', category: RoadmapCategory.tools, version: 'v2.2.0'),
    RoadmapFeature(id: 'protection-map-ui', name: 'UI Protection Map visual', description: '"Protection Map" visual berlapis, tiap lapis ada status Terdeteksi / Dilewati / Gagal + tombol bypass per lapis. Batas jujur: server-side check (Play Integrity) tidak bisa dijamin dilewati dari client saja.', category: RoadmapCategory.tools, version: 'v2.2.0'),
  ];

  static const List<RoadmapSection> sections = [
    RoadmapSection('Segera hadir — v0.2.0 (item 1–15)', v020),
    RoadmapSection('Segera hadir — v0.3.0 (item 16–29)', v030),
    RoadmapSection('Segera hadir — v0.4.0 (item 30–44)', v040),
    RoadmapSection('Segera hadir — v0.5.0 (item 45–57)', v050),
    RoadmapSection('Segera hadir — v0.6.0 (item 58–65 + Crypto Finder)', v060),
    RoadmapSection('Segera hadir — v0.7.0 (item 66–70 + AI-1–AI-20)', v070),
    RoadmapSection('Segera hadir — v0.8.0 (AI-33–AI-39 + AI Structure Mapper + AI-42 + AI-43)', v080),
    RoadmapSection('Segera hadir — v0.9.0 (item 71–75)', v090),
    RoadmapSection('Segera hadir — v1.0.0 (item 76–85 + AI-40/41)', v100),
    RoadmapSection('Segera hadir — v1.1.0 Deep Reverse (item 86–90, root-only)', v110),
    RoadmapSection('Segera hadir — v2.0.0 Deep Reverse (item 91–95, root-only)', v200),
    RoadmapSection('Segera hadir — v2.1.0 (item 96–105)', v210),
    RoadmapSection('Segera hadir — v2.2.0 Proteksi Berlapis-lapis', v220),
  ];

  static List<RoadmapFeature> get all =>
      [...v020, ...v030, ...v040, ...v050, ...v060, ...v070, ...v080, ...v090, ...v100, ...v110, ...v200, ...v210, ...v220];

  /// All roadmap features for one version, e.g. `featuresFor('v0.2.0')`.
  static List<RoadmapFeature> featuresFor(String version) =>
      all.where((f) => f.version == version).toList();
}
