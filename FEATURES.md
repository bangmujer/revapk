# Features — RevAPK

> Unreleased preview update: desktop manifest label/simple application-ID variants,
> fallback-checked locale/density/ABI slimming, bounded bidirectional static
> XREF/DOT, signed APK-set export and disposable-emulator install helper;
> mobile APKS/APKM/XAPK inventory and bounded local export. See
> [implementation status](IMPLEMENTATION_STATUS.md) for limits and test gates.

## Audit roadmap preview (unreleased)

Open Proyek → Audit APK & Protection Map. Available in source: static manifest, SDK/ABI, framework, native/JS/DEX inventory, metadata diff, configuration indicators, six-layer Protection Map, backup/restore, local HTML/JSON report, text decoder, pasted log diagnostics and timeline comparison. CLI: `dart run tool/revapk.dart --help`. These are bounded read-only foundations, not full roadmap features. See IMPLEMENTATION_STATUS.md.

Extended preview: local desktop apktool/jadx toolchain, rebuild using zipalign and user-owned apksigner keystore, signature verification, authenticated VPS audit queue, session-only client token, optional aggregate AI explanation, PDF export, backup library, DEX/ELF inventory, fully redacted credential indicators, Base32/HTML/quoted-printable/gzip/JWT and protobuf wire decoder.

The toolkit preview additionally provides local SDK variants (desktop CLI/Tk),
decoded project hash diff, bounded static Smali invoke/branch maps, AAB
universal conversion via external bundletool, mock-tested emulator smoke
orchestration, mobile batch audit, ZIP inventory search and manual per-hash
validation notes. Real-tool/runtime integration remains an acceptance gate.

Deeper analysis preview: manual decoded Smali/UI XML/PNG edits with hash checks
and independent variants, static CFG JSON/DOT, offline portable ZIP projects,
ELF symbol/dependency inspection, optional Ghidra adapter, bounded mobile
JS/text/PNG preview, rule-based crash triage and five opt-in AI audit topics.
Real Ghidra, GUI/device and deployed AI integration remain unverified.

Mobile editor/signing/review preview: manual decoded Smali/XML and existing
SDK field editing, hash-checked variant copies, optional desktop v4 signing,
selected media exports, desktop Tesseract OCR, persistent private per-hash
review notes and bounded test-emulator observation. Real VPS/device acceptance,
full source synchronization and on-device binary decoding/rebuild remain pending.

Native developer preview: Android selected DEX roundtrip using embedded
Google Smali/baksmali, manual source edits with original-hash/class-set
checks, unsigned repack and optional PKCS#12 signing, Android ML Kit/iOS
Vision OCR, encrypted owner-only project snapshots and JDB launcher.
Full binary resource compilation, multi-user live merging, and actual
device/provider/VPS acceptance are separate gates.

## Released v0.1.0 baseline

Only features verified in the v0.1.0 source are listed here.

## Proyek (Project)

- Pick a `.apk` file via the system file picker.
- Real APK info: file name, size, SHA-256 (computed in Dart), package name, version name, version code (Android `PackageManager.getPackageArchiveInfo`).
- Structure viewer: full ZIP entry list (first 30 shown), folder summary counts, whether `AndroidManifest.xml` and `.dex` files exist.
- Manifest card: shows package/version and states honestly that full binary-XML (AXML) decoding is not in v0.1.0.

## Patch

- 7 scripts, each with description, target (`smali` / `layout` / `manifest`) and risk level:
  1. Hapus Iklan AdMob (smali, medium)
  2. Hapus Iklan Unity Ads (smali, medium)
  3. Hapus Iklan AppLovin (smali, medium)
  4. Hapus Iklan Facebook Audience (smali, medium)
  5. Kosongkan Layout Iklan (layout, low)
  6. Hapus Permission AD_ID (manifest, low)
  7. Hapus Tracker / Analytics (smali, high)
- Scripts are **staged** in v0.1.0: toggling records the choice and it is saved to history. Smali execution is v0.2.0.

## Rebuild

- Extracts the APK to the app cache dir (Kotlin `unzipToCache`) and re-zips it to `Documents/RevAPK/output/` (Kotlin `rezipApk`).
- Shows status, extracted folder and output path.
- Output is **unsigned** in v0.1.0 — apksig signing is v0.2.0.

## Terminal Log (v0.1.0 UI + v0.2.0 engine)

- Log ala terminal di RevAPK: tiap aksi script/patch/decompile/rebuild tampil baris log dengan timestamp, level (INFO/SUCCESS/WARN/ERROR), warna (hijau sukses, merah gagal, kuning warning), monospace font, auto-scroll.
- Contoh baris: `[16:32:10] [PATCH] Hapus Iklan AdMob ... SUCCESS`, `[16:32:11] [DECOMPILE] classes.dex -> smali ... OK (1.234 file)`, `[16:32:12] [REBUILD] zipalign + sign v2 ... SUCCESS`.
- Fitur log: copy log, export log .txt, filter per level / per script, clear, simpan per project di Riwayat, tampilkan di tab Rebuild + halaman detail project.
- v0.1.0: log tampil di UI dari aksi nyata yang ada (pilih APK, analisa, stage script, rebuild). v0.2.0: log per tahap decompile/rebuild penuh.
- Log juga dipakai AI Crash Fix Loop + AI Agent (AI baca log ini untuk fix).

### AI Log Reader — bagian AI-42 Crash Fix Loop + Terminal Log (v0.8.0)

- AI baca seluruh Terminal Log (bukan cuma crash logcat, tapi semua baris patch/decompile/rebuild), deteksi baris ERROR/WARN, lokalisir penyebab ke file/method/script, jelasin + propose fix.
- Tombol di Terminal Log: "AI Fix Error" — AI baca log terakhir, coba fix, rebuild, cek log baru, loop sampai log bersih (ikut batas max retry + mode konfirmasi AI-42).
- AI juga bisa jawab pertanyaan soal log: "error di baris ini kenapa?" — AI jawab dari konteks log.

### Fix History Tracker — bagian AI-42 + Terminal Log (v0.8.0)

- AI simpan riwayat semua fix yang udah diterapkan per project: error apa, file/method apa, patch apa yang dipakai, kapan, hasil sukses/gagal, log sebelum/sesudah.
- Tampilan "Yang Udah Di-Fix": daftar lengkap, bisa diklik untuk lihat detail + revert fix kalau mau balik ke sebelum fix.
- AI pakai riwayat ini biar tidak ngulang fix yang sama yang sudah gagal, dan bisa jawab "ini udah pernah di-fix belum?" + "fix apa aja yang udah jalan di APK ini?".
- Riwayat kesimpen per project + bisa di-export.

## Riwayat (History)

- Every staged save / rebuild is recorded (APK name, size, SHA-256, date, script IDs, status, output path).
- Clear-all with confirmation.

## Pengaturan (Settings)

- Processing mode: Android on-device (default) vs VPS (for iPhone).
- VPS server URL field (default server URL, stored locally). The VPS server itself is TODO in v0.1.0.
- About card with the honest limits of v0.1.0.

## Not in v0.1.0 (planned)

- Full AXML manifest decoding.
- baksmali → patch → smali execution of the staged scripts.
- apksig v1+v2 signing of rebuilt APKs.
- VPS server (Node + apktool) and iPhone upload flow.

## v0.2.0 — planned (approved by Ruslim 2026-12-05)

These 15 features are approved scope for v0.2.0. None of them is in v0.1.0; they are also listed in the app under Patch → "Segera hadir — v0.2.0".

### Patch

1. Hapus cek root / emulator / debug
2. Hapus SSL pinning (untuk testing app sendiri)
3. Hapus FLAG_SECURE
4. Hapus forced update / cek versi
5. Hapus splash + iklan video reward trigger

### Reverse

6. Dex ke Java via jadx
7. Cari secret (API key / URL / token)
8. Peta panggilan method → API
9. Lihat permission + SDK + library

### Tools

10. Clone app (ganti package + resign)
11. Edit Manifest GUI
12. Slim APK (hapus bahasa / dpi / arch)

### SDK Compatibility Patcher — bagian Edit Manifest + Patch (v0.2.0, AI v0.3.0)

- Script: ubah minSdkVersion / targetSdkVersion / maxSdkVersion di AndroidManifest, tampilkan nilai asli vs baru, cek ABI native lib + permission yang berubah antar versi Android, warning kalau targetSdk naik bisa merusak perilaku app lama.
- AI: deteksi kenapa app tidak bisa install di Android baru/lama (targetSdk terlalu rendah, API deprecated, permission model beda, dll), sarankan nilai SDK yang aman, terapkan + rebuild + smoke test.
- UI: pilih "Target Android" (misal Android 8 → 14, atau 14 → 8), tampilkan sebelum/sesudah, backup asli otomatis.
- Batas jujur: ubah SDK tidak menjamin app jalan sempurna — API lama bisa crash di Android baru, perlu tes.
13. Gabung split APK + convert AAB ke APK
14. Extract APK dari app terinstall
15. Diff 2 APK + ganti base URL API

## v0.3.0 — planned (approved by Ruslim 2026-12-05)

16. Editor smali built-in + cari/ganti massal
17. Edit resource langsung (strings / warna / gambar / layout)
18. Frida hook live (butuh root)
19. Logcat + analisa crash
20. Scanner keamanan + skor risiko
21. Lihat file .so native
22. Cari JS bridge WebView + deep link
23. Keystore manager — sign v1/v2/v3/v4 + cek signature
24. Batch patch banyak APK
25. Project tersimpan
26. Script custom user
27. AI jelasin kode smali/Java + saran patch
28. VPS queue APK gede + notif selesai
29. Export laporan HTML/PDF

### AI Porting Assistant (v0.3.0)

- Kalau app tidak support di target (versi Android, ABI arm/arm64/x86, ukuran layar, dll), AI deteksi penyebab tidak support, porting otomatis (ubah SDK, tambah/hapus ABI, sesuaikan resource/density, patch API yang tidak ada di target), rebuild + tes.
- Batas jujur: porting dalam Android (versi/ABI/layar) bisa; port Android APK jadi iOS IPA TIDAK bisa otomatis (OS + API beda total).

## v0.4.0 — planned (approved by Ruslim 2026-12-05)

### AI Full Decompile/Recompile (v0.4.0)

- Satu tombol "Decompile Semua" + "Recompile Semua" — AI kerjakan seluruh proses decompile (resource + smali + manifest + asset) sampai recompile + sign, tanpa langkah manual, dengan progress + log per tahap.
- Batas jujur: porting dalam Android (versi/ABI/layar) bisa; port Android APK jadi iOS IPA TIDAK bisa otomatis (OS + API beda total).

30. Decompile .so ke pseudo-C via VPS (Ghidra)
31. Deobfuscate mapping.txt ProGuard/R8
32. AI rename class obfuscated
33. Cek APK asli vs modifikasi (cert + hash vs Play Store)
34. Scan malware VirusTotal + SDK mencurigakan
35. Dynamic sandbox emulator
36. Install APKM / XAPK / split
37. Downgrade app
38. Backup app + data (root)
39. Extract asset game Unity / Unreal
40. Dump il2cpp metadata
41. Patch tema (dark mode / font / icon pack)
  - UI Injector / Theme Injector (v0.3.0/v0.4.0, bagian Edit Resource + Patch Tema 41): script inject UI — ganti navbar (warna, tinggi, icon, posisi), sidebar/drawer (lebar, warna, menu), toolbar, warna primer/aksen, background, font, radius sudut, dark/light paksa, transparansi, blur.
  - Cara kerja: edit layout XML + colors.xml + styles.xml + drawable, atau inject overlay resource — preview sebelum apply (tampilkan sebelum/sesudah), preset tema siap pakai (Dark Elegan, Glass, Neon, Minimal, dll) + custom tema sendiri (pilih warna + font).
  - AI bantu: AI sarankan kombinasi warna/font yang cocok + deteksi layout navbar/sidebar di APK itu + generate tema otomatis.
  - Backup + revert 1 ketuk, smoke test setelah inject.
42. Translate strings otomatis
43. Cloud script store komunitas + rating
44. Mode PC companion via WiFi / Tailscale

## v0.5.0 — planned (approved by Ruslim 2026-12-05)

45. Deteksi framework (Flutter / React Native / Xamarin / Unity) + decompile khusus
46. Patch preset ala ReVanced per app populer
47. Rebuild jadi project Gradle dari APK
48. MITM proxy built-in
49. Lihat/edit SQLite + SharedPreferences (root)
50. File explorer data app + OBB
51. Generator modul LSPosed / Xposed
52. Smali diff visual
53. Gabung/pisah multi-dex
54. Simpan patch jadi profil (re-apply ke APK update)
55. Cek update APK + notif patch gagal
56. Integrasi GitHub versioning script
57. Share project decompile via link

## v0.6.0 — planned (approved by Ruslim 2026-12-05)

58. Auto-decode string — kenali Base64 / Base64URL / Base32 / Hex / URL / HTML entity / Unicode / JWT / ROT13 / quoted-printable / gzip-base64 / double-encode + decode massal + label tipe + rantai decode + tap-to-decode di viewer
59. Bongkar string encryption smali (cari method decrypt + jalankan)
60. Decode asset ter-encode
61. Protobuf decoder
62. Decode request/response network otomatis
63. Cari pola API key (AWS / Firebase / Google / Stripe / dll)
64. Export string decode ke CSV/TXT
65. Highlight string mencurigakan (URL / IP / token)
+ Crypto Finder — cari kode pembuat HMAC (`Mac.getInstance` HmacSHA256/512, `SecretKeySpec`), hash (`MessageDigest`), enkripsi (`Cipher` AES/RSA/DES), signature (`Signature.getInstance`), JWT sign, OAuth/API request signing; tampilkan method + algoritma + key + input yang di-sign (dirinci juga di AI Assistant v0.7.0, AI-4)

### Secret Finder — penguat item 7 + 63 + 67 (v0.6.0)

- Script Secret Finder: scan semua file APK (strings, smali, resources, assets, native .so) cari pola: salt key (`salt=`, `SALT`, `salt_key`), API key (`AIza`, `AKIA`, `sk-`, `ghp_`, `xox-`, dll), secret key, token (Bearer / JWT), password, private key (`BEGIN PRIVATE KEY`), AWS, Firebase, Stripe, Google, dll — tampilkan file + baris + nilai (mask sebagian) + tipe + confidence.
- AI Secret Finder: AI cari semua juga, kenali pola yang tidak ketemu regex biasa, jelasin key itu buat apa (API apa, layanan apa), seberapa bahaya kalau bocor, saran rotasi / hapus. (Terkait AI-4 deteksi crypto + AI-5 deteksi encoding.)
- Export hasil ke CSV/TXT + highlight di viewer.
- Batas: hanya tampilkan untuk analisa app sendiri / audit, mask nilai sensitif di laporan default.

### JS Multi-Layer Decoder — bagian Auto-decode 58 + Analisis (v0.6.0)

- Cari semua file JS di APK (assets, res, WebView, React Native bundle, dll), tampilkan daftar + ukuran + lokasi.
- Decode berlapis otomatis: deteksi Base64/Hex/URL/Unicode/eval/packer JS (obfuscator) berlapis, decode rekursif sampai dapat kode asli, tampilkan rantai decode per lapis + kode hasil per lapis.
- AI: baca JS hasil decode, jelasin fungsi tiap bagian Bahasa Indonesia, cari API key/URL/token/HMAC di JS, cari eval/WASM, cari secret.
- Script juga bisa lakukan hal yang sama (tanpa AI): decode + scan + export JS hasil decode.
- Batas: Hermes bytecode React Native perlu langkah khusus (decompile Hermes) — masuk scope terpisah kalau perlu.

## v0.7.0 — planned (approved by Ruslim 2026-12-05)

66. Replay signing (reproduce signature pakai key yang ketemu)
67. Cari hardcoded secret key / password
68. Cari cert pinning (pin SHA-256)
69. Cari custom crypto (loop XOR, RC4 manual)
70. Visualisasi alur crypto (input → hash/HMAC → output)

### AI Assistant (core, lintas semua versi — v0.7.0)

**Prinsip: AI di RevAPK NURUT SEMUA PERINTAH user di app ini** — cari, decode, patch, rebuild, jelasin, fix, porting, dll — sesuai mode konfirmasi yang dipilih (Auto / Tanya dulu / Tutor-only). Pengecualian yang TETAP berlaku dan jangan diubah: bypass kunci password app orang + unlock premium / fitur tersembunyi akun lain — itu sudah ditolak Ruslim sendiri dan tetap tidak dibangun. Selain itu, AI nurut semua.

Sub-fitur AI-1 sampai AI-20, semua disetujui:

- AI-1 Auto-label komponen
- AI-2 Deteksi framework + SDK
- AI-3 Deteksi iklan & tracker + penjelasan
- AI-4 Deteksi crypto (gabung Crypto Finder)
- AI-5 Deteksi encoding + confidence
- AI-6 Skor risiko 0–100
- AI-7 Jelaskan smali Bahasa Indonesia
- AI-8 Rename obfuscated
- AI-9 Ringkas class
- AI-10 Call graph + alur
- AI-11 Decode semua string + jelasin
- AI-12 Bongkar string encryption
- AI-13 Decode JWT / protobuf / gzip + jelasin field
- AI-14 Patch Advisor
- AI-15 Generate patch smali
- AI-16 Cek patch aman
- AI-17 Auto-fix patch gagal
- AI-18 Chat AI per APK + riwayat
- AI-19 Laporan 1 halaman export PDF/HTML
- AI-20 Pengaturan AI (provider, API key, mode hemat / via VPS)

Catatan: AI butuh API key (user isi di Pengaturan) atau via VPS — jangan klaim on-device kalau belum. Crypto Finder (cari kode HMAC/hash/enkripsi/signature/JWT/OAuth) adalah bagian dari AI Assistant ini.

## v0.8.0 — planned (approved by Ruslim 2026-12-05)

- AI-33 AI debug rebuild (baca log error + kasih fix)
- AI-34 AI generate script Frida
- AI-35 AI tutor reverse langkah-demi-langkah
- AI-36 AI prediksi kompatibilitas
- AI-37 AI saran app alternatif open-source
- AI-38 AI bikinin icon + nama clone
- AI-39 AI rangkum changelog bahasa biasa
- AI-42 AI Crash Fix Loop — AI baca logcat/stack trace crash, lokalisir ke file smali/method/baris penyebab, jelasin penyebab Bahasa Indonesia + tutor langkah fix, propose + terapkan patch otomatis, rebuild + reinstall + smoke test ulang, kalau masih error AI baca log baru + coba fix berikutnya, loop sampai berhasil (batas maks percobaan, backup APK asli selalu ada, jangan loop tanpa batas). Tiap iterasi AI kasih tutor kenapa fix ini dicoba + kenapa sebelumnya gagal.
  - Batas percobaan: setting max retry, default 5x (pilihan 3/5/10 di Pengaturan AI). Loop berhenti kalau sudah max + lapor semua percobaan yang gagal + saran manual.
  - Mode konfirmasi sebelum apply fix (3 mode di Pengaturan): Auto (langsung apply + rebuild), Tanya dulu (tampilkan fix + alasan + risiko, user setuju baru apply — default), Tutor-only (AI hanya jelasin + kasih kode fix, user yang apply manual). Default: Tanya dulu untuk patch berisiko, Auto untuk fix rendah risiko.
- AI-43 AI Agent Mode / AI Autonomous — user ketik tujuan pakai bahasa biasa ("hapus iklan + bypass root + decode semua string"), AI cari sendiri semua lokasi yang relevan di APK (smali, manifest, resource, crypto, string), kerjakan semua patch + decode + bypass berurutan, rebuild + smoke test + fix loop kalau crash, lapor hasil per langkah. AI punya tools: search code, read file, patch, decode, test. Mode: Auto (kerjakan semua langsung) / Tanya dulu per langkah berisiko (default) / Tutor (AI jelasin rencana, user setuju baru jalan). Batas: max langkah + max retry, backup asli selalu ada.

### AI Structure Mapper (v0.8.0)

AI harus tahu STRUKTUR APLIKASI secara keseluruhan + jelasin SEMUA fungsi secara detail:

- Peta struktur lengkap (package → class → method, Activity / Service / Receiver / Provider, resource, asset, native lib)
- Tap node mana pun → AI jelasin detail fungsinya Bahasa Indonesia (misal "smali ini untuk apa, method ini ngapain, dipanggil dari mana, manggil apa")
- Jelasin alur end-to-end (misal MainActivity → Login → API)
- Jelasin per-method + per-file + rangkuman per-package
- Generate dokumentasi struktur app

## v1.1.0 — planned (approved by Ruslim 2026-12-05) — Deep Reverse, advanced / root-only

86. Dump dex dari memori (unpacking packer)
  - 86a DexProtector unpack (PRIORITAS): dex terenkripsi, di-decrypt pas runtime — dump via Frida hook DexFile / memory scan magic dex 035–039 setelah load, simpan dex asli.
  - 86b Bangcle unpack (PRIORITAS): hook lib native Bangcle, dump dex setelah di-unpack di memori.
  - 86c Packer umum (PRIORITAS): deteksi packer (DexProtector / Bangcle / Arxan / jiagu / dll dari signature lib + manifest), pilih metode dump yang cocok, fallback memory scan.
  - UI di RevAPK: tombol "Dump Dex (Packer)" — cek root + Frida server, launch app target, dump, tampilkan daftar dex hasil dump, langsung bisa di-decompile seperti APK biasa.
  - Batas jujur: butuh root + Frida, Android 8–14, tidak semua versi packer bisa dijamin, untuk analisa app sendiri / security research.
87. Frida deep hook semua method 1 class
88. Native hook .so via Frida Interceptor
89. Taint tracking (IMEI / lokasi → server)
90. XREF + control flow graph

## v2.2.0 — planned (approved by Ruslim 2026-12-05) — Deep Reverse, Proteksi Berlapis-lapis

- Deteksi lapisan: scan APK + tampilkan peta lapisan proteksi — Layer 1 Packer (DexProtector / Bangcle / dll), Layer 2 Obfuscation (ProGuard/R8 + string encryption + control-flow), Layer 3 Anti-root / emulator / debug / tamper / signature, Layer 4 SSL pinning, Layer 5 Native check di .so, Layer 6 Server-side (Play Integrity / SafetyNet) — + skor per lapisan + bukti (file/method yang ketemu).
- Bypass berantai (chain): lewati lapis demi lapis berurutan — dump dex dulu, baru deobfuscate, baru patch anti-check satu per satu, tes setelah tiap lapis, AI bantu urutan + jelasin tiap lapis. Kalau 1 lapis gagal, AI kasih alternatif metode + lanjut ke lapis berikutnya yang bisa.
- UI: "Protection Map" visual berlapis, tiap lapis ada status Terdeteksi / Dilewati / Gagal + tombol bypass per lapis.
- Batas jujur: server-side check (Play Integrity) tidak bisa dijamin dilewati dari client saja.

## v2.1.0 — planned (approved by Ruslim 2026-12-05)

96. Dump keystore/key dari memori
97. Hook Binder IPC
98. Fuzzing otomatis
99. Replay network
100. Decrypt database SQLCipher kalau key ketemu
101. Timeline perilaku app 60 detik pertama
102. Bandingin perilaku 2 versi app
103. Generator modul Magisk dari patch
104. Sandbox internal (emulator mini)
105. AI cari celah keamanan + skor

## v2.0.0 — planned (approved by Ruslim 2026-12-05) — Deep Reverse, advanced / root-only

91. API monitoring live
92. Memory dump + heap analysis
93. Unpack + deobfuscate otomatis
94. Symbolic execution
95. Bypass anti-reverse total sekali tap

Catatan jujur: fitur 86–95 butuh root + Frida + engine berat (unpacking, hooking native, taint tracking, symbolic execution). Ini fitur advanced/root-only — bukan untuk HP tanpa root, dan sebagian besar prosesnya lewat VPS/engine native, bukan sekadar UI.

## v1.0.0 — planned (approved by Ruslim 2026-12-05)

76. Auto-backup + restore 1 ketuk
77. One-tap "Bersihin APK ini" (AI putusin patch aman)
78. Smoke test install + launch
79. Deep link + intent tester
80. Tangkap traffic tanpa root (VPN service)
81. Smali debugger breakpoint
82. OCR + media extractor
83. Mode tutorial pemula
84. Rating komunitas script/patch
85. Cloud backup project + sync antar HP
- AI-40 AI putusin backup (patch berisiko atau tidak)
- AI-41 AI analisa smoke test (kenapa crash, method mana)

## v0.9.0 — planned (approved by Ruslim 2026-12-05)

71. Web dashboard RevAPK
72. Desktop companion + CLI Termux/PC
73. Auto-patch saat APK update
74. Library APK manager
75. Mode tim share + komentar
