# Changelog

> Unreleased preview update: desktop manifest label/simple application-ID variants,
> fallback-checked locale/density/ABI slimming, bounded bidirectional static
> XREF/DOT, signed APK-set export and disposable-emulator install helper;
> mobile APKS/APKM/XAPK inventory and bounded local export. See
> [implementation status](IMPLEMENTATION_STATUS.md) for limits and test gates.

## Unreleased — native DEX workspace, OCR and encrypted snapshot sync

- Bounded embedded Google Smali/baksmali developer APK DEX roundtrip, single-source editing, explicit PKCS#12 signing/re-alignment/verification and local export; original remains unchanged.
- Android bundled ML Kit Latin OCR and iOS Vision OCR for selected local images.
- Owner-only AES-GCM encrypted project archive snapshot push/pull/delete and interactive JDB launcher for debuggable disposable-emulator apps.
- Real JVM Smali roundtrip and Android device acceptance workflow. Actual runtime results pending on current commit.

## Unreleased — mobile editor, signing and private team review

- Mobile manual decoded Smali/XML editor, literal find/replace, numeric manifest SDK form, diff preview and independent hash-checked file copies.
- Desktop optional v4 APK signing and explicit .idsig verification; CI disposable-key check.
- Bounded selected media extraction and desktop Tesseract OCR, verified on a synthetic image locally.
- Persistent private per-hash review notes with a separate scoped shared token and mobile sync screen.
- Operator VPS systemd/Caddy/env templates and health check. Optional disposable-emulator process/JDWP/log-count observation.
- Full on-device decompilation/rebuild, actual VPS/device acceptance and multi-user project sync are still pending.

## Unreleased — source editing and deeper analysis preview

- Manual decoded Smali, UI resource XML and PNG editing with expected-hash checks, diff preview and independent variants (CLI/Tk).
- Intraprocedural Smali CFG with JSON/DOT, branch/switch/exception edges; offline portable project ZIP with integrity verification.
- ELF symbols, dependencies and optional local Ghidra report adapter. Actual Ghidra integration remains unverified.
- Bounded mobile JS/text/PNG asset preview, local crash triage and five opt-in AI audit topics.
- No release version bump; external-tool and device acceptance gates still apply.

## Unreleased — toolkit and validation preview

- Desktop numeric SDK/manifest variants with original-project preservation, optional Tk project GUI, class-level R8 mapping annotations, direct Smali invoke/branch references and decoded project hash diff.
- Owned AAB conversion to a signed universal APK using local bundletool and apksigner; no arbitrary split merge.
- Explicit disposable-emulator smoke-test orchestration for developer-owned debug builds (mock tests, not real-device verification).
- Mobile batch static audit and JSON export, searchable archive inventory, per-hash manual Protection Map validation checklist.
- Explicit decoder CSV/TXT export, developer debug APK export (base and splits separately), and FilePicker v13 API corrections.
- Still a preview; not a claim that all roadmap milestones are complete.

## Unreleased — extended roadmap preview

- Add local companion decode/rebuild/align/sign/verify with external trusted
  apktool/jadx/Android SDK tools and user-owned keystore. No auto-install.
- Add authenticated private Node audit worker, bounded queue, raw-file
  cleanup, explicit HTTPS Flutter upload, optional aggregate AI explanation.
- Add DEX class/method reference inventory, ELF header metadata, redacted
  credential indicator counts, PDF, backup library and extra text/protobuf
  decoders with bounds.
- Node orchestration/HTTP contract tests; Flutter fixtures and actual built
  APK signature check in CI. External engine/provider deployment still required.

## Unreleased — audit roadmap preview

- Static, bounded APK audit: AXML manifest metadata, SDK/ABI compatibility, framework/native/JS inventory, DEX header counts, CRC/size diff.
- Six-layer evidence-backed Protection Map (no bypass or runtime claims), configuration indicators, local text decode, manually supplied logcat diagnostics and first-minute comparison.
- SHA-256-verified backup/restore and local HTML/JSON export; shared PC/Termux CLI and offline dashboard.
- Harden ZIP extraction, stream SHA-256, avoid stale APK state, move native work off UI thread.
- Add synthetic-fixture unit tests and PR test gate. Flutter validation required; no release version bump.

See IMPLEMENTATION_STATUS.md for limitations and incomplete roadmap items.

## v2.2.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet. Deep Reverse — proteksi berlapis-lapis.

- Protection Map: deteksi 6 lapisan proteksi (packer, obfuscation, anti-root/emulator/debug/tamper/signature, SSL pinning, native check di .so, server-side Play Integrity/SafetyNet) + skor per lapisan + bukti.
- Bypass berantai lapis demi lapis (dump dex → deobfuscate → patch anti-check), tes setelah tiap lapis, AI bantu urutan + alternatif bila satu lapis gagal.
- UI Protection Map visual per lapis (Terdeteksi / Dilewati / Gagal) + tombol bypass per lapis.
- Batas jujur: server-side check (Play Integrity) tidak bisa dijamin dilewati dari client saja.

## v2.1.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Dump keystore/key dari memori, hook Binder IPC, fuzzing otomatis, replay network.
- Decrypt database SQLCipher kalau key ketemu, timeline perilaku app 60 detik pertama, bandingin perilaku 2 versi app.
- Generator modul Magisk dari patch, sandbox internal (emulator mini), AI cari celah keamanan + skor.

## v2.0.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet. Deep Reverse, advanced / root-only (butuh root + Frida + engine berat).

- API monitoring live, memory dump + heap analysis, unpack + deobfuscate otomatis, symbolic execution, bypass anti-reverse total sekali tap.

## v1.1.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet. Deep Reverse, advanced / root-only (butuh root + Frida + engine berat).

- Dump dex dari memori (unpacking packer), Frida deep hook semua method 1 class, native hook .so via Frida Interceptor, taint tracking (IMEI/lokasi → server), XREF + control flow graph.
- Prioritas packer bypass + dump (bagian dari item 86 + 93): 86a DexProtector unpack (Frida hook DexFile / memory scan magic dex 035–039 setelah load), 86b Bangcle unpack (hook lib native Bangcle), 86c deteksi packer umum (DexProtector/Bangcle/Arxan/jiagu/dll dari signature lib + manifest) + fallback memory scan; UI tombol "Dump Dex (Packer)" (cek root + Frida server, launch app target, dump, daftar dex hasil dump langsung bisa di-decompile). Batas jujur: butuh root + Frida, Android 8–14, tidak semua versi packer bisa dijamin, untuk analisa app sendiri / security research.

## v1.0.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Auto-backup + restore 1 ketuk, one-tap "Bersihin APK ini" (AI putusin patch aman), smoke test install + launch.
- Deep link + intent tester, tangkap traffic tanpa root (VPN service), smali debugger breakpoint.
- OCR + media extractor, mode tutorial pemula, rating komunitas script/patch, cloud backup project + sync antar HP.
- AI-40 AI putusin backup (patch berisiko atau tidak), AI-41 AI analisa smoke test (kenapa crash, method mana).

## v0.9.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Web dashboard RevAPK, desktop companion + CLI Termux/PC.
- Auto-patch saat APK update, library APK manager, mode tim share + komentar.

## v0.8.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- AI-33 AI debug rebuild (baca log error + kasih fix), AI-34 generate script Frida, AI-35 tutor reverse langkah-demi-langkah, AI-36 prediksi kompatibilitas, AI-37 saran app alternatif open-source, AI-38 bikinin icon + nama clone, AI-39 rangkum changelog bahasa biasa.
- AI-42 AI Crash Fix Loop: baca logcat/stack trace crash, lokalisir ke file smali/method/baris penyebab, jelasin penyebab Bahasa Indonesia + tutor langkah fix, propose + terapkan patch otomatis, rebuild + reinstall + smoke test ulang, loop dengan batas maks percobaan sampai berhasil (backup APK asli selalu ada).
- AI Log Reader (bagian AI-42 + Terminal Log): AI baca seluruh Terminal Log (semua baris patch/decompile/rebuild, bukan cuma crash logcat), deteksi baris ERROR/WARN, lokalisir penyebab ke file/method/script, jelasin + propose fix; tombol "AI Fix Error" di Terminal Log — AI baca log terakhir, coba fix, rebuild, cek log baru, loop sampai log bersih (ikut batas max retry + mode konfirmasi AI-42); AI jawab pertanyaan soal log dari konteks log.
- Fix History Tracker (bagian AI-42 + Terminal Log): AI simpan riwayat semua fix per project (error apa, file/method apa, patch apa, kapan, sukses/gagal, log sebelum/sesudah); tampilan "Yang Udah Di-Fix" (klik untuk detail + revert); AI pakai riwayat ini supaya tidak mengulang fix yang sudah gagal + bisa jawab "ini udah pernah di-fix belum?" / "fix apa aja yang udah jalan di APK ini?"; riwayat per project + bisa di-export.
- AI-42 (tambahan): batas percobaan — setting max retry default 5x (pilihan 3/5/10 di Pengaturan AI); loop berhenti kalau sudah max + lapor semua percobaan gagal + saran manual. Mode konfirmasi sebelum apply fix: Auto (langsung apply + rebuild), Tanya dulu (tampilkan fix + alasan + risiko, user setuju baru apply — default), Tutor-only (AI hanya jelasin + kasih kode fix). Default: Tanya dulu untuk patch berisiko, Auto untuk fix rendah risiko.
- AI-43 AI Agent Mode / AI Autonomous: user ketik tujuan bahasa biasa, AI cari sendiri semua lokasi relevan di APK lalu kerjakan semua patch + decode + bypass berurutan, rebuild + smoke test + fix loop kalau crash, lapor hasil per langkah. Tools AI: search code, read file, patch, decode, test. Mode: Auto / Tanya dulu per langkah berisiko (default) / Tutor. Batas: max langkah + max retry, backup asli selalu ada.
- AI Structure Mapper: peta struktur lengkap (package → class → method, Activity/Service/Receiver/Provider, resource, asset, native lib); tap node mana pun AI jelasin detail fungsinya Bahasa Indonesia; jelasin alur end-to-end; jelasin per-method + per-file + rangkuman per-package; generate dokumentasi struktur app.

## v0.7.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Replay signing (reproduce signature pakai key yang ketemu), cari hardcoded secret key/password, cari cert pinning (pin SHA-256), cari custom crypto (loop XOR, RC4 manual), visualisasi alur crypto (input → hash/HMAC → output).
- AI Assistant (core, lintas semua versi) — AI-1..AI-20: auto-label komponen; deteksi framework+SDK; deteksi iklan & tracker + penjelasan; deteksi crypto (Crypto Finder: `Mac.getInstance` HmacSHA256/512, `SecretKeySpec`, `MessageDigest`, `Cipher` AES/RSA/DES, `Signature.getInstance`, JWT sign, OAuth/API request signing); deteksi encoding + confidence; skor risiko 0–100; jelaskan smali Bahasa Indonesia; rename obfuscated; ringkas class; call graph + alur; decode semua string + jelasin; bongkar string encryption; decode JWT/protobuf/gzip + jelasin field; Patch Advisor; generate patch smali; cek patch aman; auto-fix patch gagal; chat AI per APK + riwayat; laporan 1 halaman export PDF/HTML; pengaturan AI (provider, API key, mode hemat / via VPS).
- AI butuh API key (user isi di Pengaturan) atau via VPS — tidak diklaim on-device.

## v0.6.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Auto-decode string: kenali Base64/Base64URL/Base32/Hex/URL/HTML entity/Unicode/JWT/ROT13/quoted-printable/gzip-base64/double-encode + decode massal + label tipe + rantai decode + tap-to-decode di viewer.
- Bongkar string encryption smali (cari method decrypt + jalankan), decode asset ter-encode, protobuf decoder.
- Decode request/response network otomatis, cari pola API key (AWS/Firebase/Google/Stripe/dll).
- Export string decode ke CSV/TXT, highlight string mencurigakan (URL/IP/token).
- Secret Finder (penguat item 7 + 63 + 67): scan strings/smali/resources/assets/.so cari salt key, API key (AIza/AKIA/sk-/ghp_/xox-/dll), secret key, token (Bearer/JWT), password, private key, AWS/Firebase/Stripe/Google — tampilkan file + baris + nilai ter-mask + tipe + confidence; AI Secret Finder kenali pola di luar regex, jelasin key buat apa + bahaya bocor + saran rotasi/hapus; export CSV/TXT + highlight di viewer; hanya untuk analisa app sendiri / audit, nilai sensitif di-mask di laporan default.
- JS Multi-Layer Decoder (bagian Auto-decode 58 + Analisis): cari semua file JS di APK (assets, res, WebView, React Native bundle, dll) + daftar + ukuran + lokasi; decode berlapis otomatis (Base64/Hex/URL/Unicode/eval/packer JS obfuscator) rekursif sampai kode asli, tampilkan rantai decode per lapis + kode hasil per lapis; AI baca JS hasil decode, jelasin fungsi tiap bagian Bahasa Indonesia, cari API key/URL/token/HMAC, cari eval/WASM, cari secret; script bisa lakukan hal yang sama tanpa AI (decode + scan + export JS hasil decode). Batas: Hermes bytecode React Native perlu langkah khusus (decompile Hermes) — scope terpisah kalau perlu.

## v0.5.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Deteksi framework (Flutter/React Native/Xamarin/Unity) + decompile khusus, patch preset ala ReVanced per app populer.
- Rebuild jadi project Gradle dari APK, MITM proxy built-in.
- Lihat/edit SQLite + SharedPreferences (root), file explorer data app + OBB.
- Generator modul LSPosed/Xposed, smali diff visual, gabung/pisah multi-dex.
- Simpan patch jadi profil (re-apply ke APK update), cek update APK + notif patch gagal.
- Integrasi GitHub versioning script, share project decompile via link.

## v0.4.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Decompile .so ke pseudo-C via VPS (Ghidra), deobfuscate mapping.txt ProGuard/R8, AI rename class obfuscated.
- AI Full Decompile/Recompile: satu tombol "Decompile Semua" + "Recompile Semua" — AI kerjakan seluruh proses decompile (resource + smali + manifest + asset) sampai recompile + sign, tanpa langkah manual, dengan progress + log per tahap. Batas jujur: port Android APK jadi iOS IPA TIDAK bisa otomatis (OS + API beda total).
- Cek APK asli vs modifikasi (cert + hash vs Play Store), scan malware VirusTotal + SDK mencurigakan, dynamic sandbox emulator.
- Install APKM/XAPK/split, downgrade app, backup app + data (root).
- Extract asset game Unity/Unreal, dump il2cpp metadata.
- Patch tema (dark mode/font/icon pack), translate strings otomatis.
- UI Injector / Theme Injector (bagian Edit Resource + Patch Tema 41): ganti navbar (warna, tinggi, icon, posisi), sidebar/drawer (lebar, warna, menu), toolbar, warna primer/aksen, background, font, radius sudut, dark/light paksa, transparansi, blur — via edit layout XML + colors.xml + styles.xml + drawable atau inject overlay resource; preview sebelum/sesudah, preset tema (Dark Elegan, Glass, Neon, Minimal, dll) + custom tema; AI sarankan kombinasi warna/font + deteksi layout navbar/sidebar + generate tema otomatis; backup + revert 1 ketuk, smoke test setelah inject.
- Cloud script store komunitas + rating, mode PC companion via WiFi/Tailscale.

## v0.3.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Editor smali built-in + cari/ganti massal, edit resource langsung (strings/warna/gambar/layout).
- Frida hook live (butuh root), logcat + analisa crash, scanner keamanan + skor risiko.
- Lihat file .so native, cari JS bridge WebView + deep link.
- Keystore manager — sign v1/v2/v3/v4 + cek signature, batch patch banyak APK.
- Project tersimpan, script custom user.
- AI jelasin kode smali/Java + saran patch.
- VPS queue APK gede + notif selesai, export laporan HTML/PDF.
- AI Porting Assistant: kalau app tidak support di target (versi Android, ABI arm/arm64/x86, ukuran layar, dll), AI deteksi penyebab tidak support, porting otomatis (ubah SDK, tambah/hapus ABI, sesuaikan resource/density, patch API yang tidak ada di target), rebuild + tes. Batas jujur: porting dalam Android bisa; port Android APK jadi iOS IPA TIDAK bisa otomatis.

## v0.2.0 — planned (approved 2026-12-05)

Scope approved by Ruslim; not built yet.

- Patch: hapus cek root/emulator/debug, hapus SSL pinning (testing app sendiri), hapus FLAG_SECURE, hapus forced update/cek versi, hapus splash + iklan video reward trigger.
- Reverse: dex ke Java via jadx, cari secret (API key/URL/token), peta panggilan method → API, lihat permission + SDK + library.
- Tools: clone app (ganti package + resign), Edit Manifest GUI, Slim APK (hapus bahasa/dpi/arch), gabung split APK + convert AAB ke APK, extract APK dari app terinstall, diff 2 APK + ganti base URL API.
- SDK Compatibility Patcher (bagian Edit Manifest + Patch): ubah minSdkVersion/targetSdkVersion/maxSdkVersion di AndroidManifest (tampilkan asli vs baru), cek ABI native lib + permission antar versi Android, warning kalau targetSdk naik bisa merusak app lama; AI deteksi kenapa app tidak bisa install di Android baru/lama + sarankan nilai SDK aman + terapkan + rebuild + smoke test; UI pilih "Target Android" (misal 8 → 14 atau 14 → 8), tampilkan sebelum/sesudah, backup asli otomatis. Batas jujur: ubah SDK tidak menjamin app jalan sempurna — API lama bisa crash di Android baru, perlu tes.
- Plus v0.1.0 leftovers: decode AXML penuh, eksekusi patch smali, signing apksig v1+v2, server VPS (Node + apktool).

## v0.1.0 — 2026-12-05

First release.

- Flutter UI with 5 tabs: Proyek, Patch, Rebuild, Riwayat, Pengaturan.
- Pick an APK, show real info (name, size, SHA-256, package, version via `PackageManager`).
- APK structure viewer (ZIP entries, folder summary, manifest/DEX presence).
- 7 staged patch scripts: AdMob, Unity, AppLovin, Facebook Audience ad removal, empty ad layouts, remove `AD_ID` permission, remove trackers/analytics. Staged only — execution lands in v0.2.0.
- Rebuild: unzip + re-zip round-trip to an output folder. Output is unsigned in v0.1.0.
- Terminal Log in the Rebuild tab: timestamped log lines (INFO/SUCCESS/WARN/ERROR, color-coded, monospace, auto-scroll) from real actions (pick APK, analyze, stage scripts, rebuild); copy, export .txt, filter, clear, saved per project in History.
- Project history in SharedPreferences.
- Settings: Android on-device vs VPS (iPhone) mode + VPS server URL (server itself is TODO).
- CI: APK (Linux) + IPA (macOS, unsigned) builds, versioned + `latest` releases.
