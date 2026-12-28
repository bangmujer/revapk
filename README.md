<p align="center"><img src="assets/logo.png" width="128" alt="RevAPK logo"></p>

> Unreleased preview update: desktop manifest label/simple application-ID variants,
> fallback-checked locale/density/ABI slimming, bounded bidirectional static
> XREF/DOT, signed APK-set export and disposable-emulator install helper;
> mobile APKS/APKM/XAPK inventory and bounded local export. See
> [implementation status](IMPLEMENTATION_STATUS.md) for limits and test gates.

# RevAPK

**RevAPK — APK decompile / recompile toolkit.**

Pick an APK, inspect its structure, stage patch scripts (ad removal, tracker removal), and rebuild it. Android-first, on-device. iPhone is supported through an optional VPS mode.

## Audit roadmap preview (development branch)

The release version remains v0.1.0. This development slice adds **Audit APK &
Protection Map** under **Proyek**, on Android and iOS (local static analysis).
It does not complete all planned milestones.

- Bounded, CRC-checked ZIP reads; compiled AXML manifest metadata (package,
  permission, min/target/max SDK, components, libraries and configuration).
- Static compatibility checks against a selected Android API and native ABI.
- ZIP metadata diff, framework/native library/JS inventory, DEX header counts.
- Six-layer Protection Map with static indicators, evidence and explicit
  unverified status; no security-control bypass or live instrumentation.
- Configuration-risk heuristic, local text decoder, imported logcat diagnostics
  and first-minute event-count comparison (no live collection or AI).
- SHA-256-verified original backup and restore to a new file, export HTML/JSON.
- Local PC/Termux CLI and offline HTML dashboard; no network required.

Run the companion after `flutter pub get`:

```sh
dart run tool/revapk.dart scan sample.apk
dart run tool/revapk.dart diff original.apk updated.apk
dart run tool/revapk.dart dashboard report.html original.apk updated.apk
```

### Extended preview (PR development)
- Desktop apktool/jadx decode, apktool rebuild + zipalign + apksigner with a
  user-owned local keystore; explicit signature verification, no auto-install.
  See [companion setup](companion/README.md).
- Authenticated Node VPS worker with a bounded static audit queue and
  optional explicit AI explanation from redacted aggregates. Needs your own
  deployment; see [worker setup](server/README.md).
- Additional DEX class/method-ID and ELF headers, redacted credential
  indicator counts, PDF reports, local backup library, extra decoder
  formats and protobuf wire inspection.

See [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) for the actual
coverage and dependencies across v0.2.0–v2.2.0. The main roadmap below remains
as approved historical scope, not a release claim.

### Native developer workspace, OCR and encrypted snapshots

- Android-only developer DEX workspace for a selected debuggable APK:
  manual Smali edit, DEX assembly, new unsigned APK, optional PKCS#12 signing
  and verification. Existing binary resources/manifest are preserved.
- Device-native local Latin OCR on Android (bundled ML Kit) and iOS Vision.
- Encrypted desktop project ZIP snapshots to optional private worker, and
  interactive JDB launcher for a selected debuggable emulator process.
- Actual JVM Smali tests and a separate emulator acceptance workflow.

### Mobile editing, signing and private review preview

- Mobile manual decoded Smali/XML editor with manifest SDK form, find/replace,
  diff preview and new local variants (not a DEX/AXML compiler).
- Local v4 signing/idsig verification, selected media extraction and desktop
  Tesseract OCR for owned PNG files.
- Private HTTPS worker review notes by APK hash, separate shared team token,
  optional process/JDWP observation on disposable test emulators.
- Worker deployment templates under [server/deploy](server/deploy).

### Source editing and deeper analysis preview

- Desktop manual decoded Smali/UI XML/PNG edits with hash-checked variants,
  diff preview and offline project ZIP import/export.
- Static per-method Smali CFG (JSON/DOT), ELF symbols/dependencies and optional
  local Ghidra report adapter; real Ghidra integration not yet verified.
- Mobile bounded text/JS/PNG preview and local crash triage.
- Opt-in aggregate AI audit topics on the private worker, cached per topic.

### Toolkit and validation preview

New source on the preview branch: local desktop SDK variants and editor GUI,
decoded project hash diff, Smali direct invocation and branch-reference map,
AAB universal APK conversion with local tools, and disposable-emulator smoke
test orchestration. The Flutter app adds batch audit, searchable APK inventory,
a per-hash manual validation checklist, CSV/TXT decoder export, and explicit export
of Android launchable debug APKs with separate base/split copies. See [companion instructions](companion/README.md)
and [implementation status](IMPLEMENTATION_STATUS.md) for exact limits.

## What v0.1.0 actually does (released baseline)

- Pick an `.apk` file and show real info: file name, size, SHA-256, package name, version name/code (via Android `PackageManager`).
- List the APK's ZIP structure (entries, folders, sizes) — natively in Kotlin on Android, with a pure-Dart fallback elsewhere.
- Show whether `AndroidManifest.xml` and DEX files are present.
- Stage patch scripts (toggle on/off): remove AdMob / Unity / AppLovin / Facebook Audience ads, empty ad layouts, remove the `AD_ID` permission, remove trackers/analytics.
- Rebuild: extract (unzip) + re-zip the APK to an output folder.
- Terminal Log in the Rebuild tab: timestamped, color-coded log lines (INFO/SUCCESS/WARN/ERROR, monospace, auto-scroll) from real actions, with copy / export .txt / filter / clear, saved per project in History.
- Project history persisted locally (APK, date, chosen scripts, status).
- Settings: processing mode — Android on-device (default) or VPS (for iPhone) — plus the VPS server URL.

## Developing

See [`BUILDING.md`](BUILDING.md) for the source structure map
(`lib/src/{app,core,features,widgets}`), the maintenance rules
(one file = one responsibility, ~300 lines max, doc comments, constants
in `AppConstants`, tests per feature), and how to add a new feature.

## Honest limits (v0.1.0)

- **Full apktool Java cannot run on a phone.** The v0.1.0 engine is Flutter UI + a native Kotlin engine doing ZIP-level work: unzip, list entries, package info, re-zip. It is not apktool.
- **Binary XML is not fully decoded yet.** `AndroidManifest.xml` inside an APK is binary XML; full AXML decoding lands in v0.2.0. v0.1.0 shows package/version from `PackageManager` and whether the manifest exists.
- **Patch scripts are staged, not executed, in v0.1.0.** Toggling a script records the choice; the smali execution (baksmali → patch → smali) lands in v0.2.0.
- **Rebuilt APKs are NOT signed in v0.1.0.** Full signing (apksig v1+v2) lands in v0.2.0, so a v0.1.0 output cannot be installed directly yet.
- **The VPS server does not exist yet in v0.1.0.** The iPhone/VPS mode stores the server URL, but there is no server to call until the Node + apktool server is deployed on the VPS (planned).

## Platforms

| Platform | Mode | Status in v0.1.0 |
| --- | --- | --- |
| Android | On-device (Kotlin engine) | Supported |
| iOS | Via VPS (optional) | UI only — server TODO |

## Install

Download the APK from the Releases page (`latest` for the newest build, or the versioned tag e.g. `v0.1.0`).

## Build from source

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter build apk --release
```

Note: plain `flutter analyze` treats info-level lints as fatal in this project; use `--no-fatal-infos`.

## Planned — v0.2.0 (approved)

15 features approved as v0.2.0 scope (also listed in-app under Patch → "Segera hadir — v0.2.0"):

- **Patch:** remove root/emulator/debug checks, remove SSL pinning (own-app testing), remove `FLAG_SECURE`, remove forced update/version check, remove splash + rewarded-video triggers.
- **Reverse:** dex → Java via jadx, secret finder (API keys / URLs / tokens), method → API call map, permission + SDK + library viewer.
- **Tools:** app clone (change package + re-sign), Manifest GUI editor, Slim APK (drop languages/dpi/arch), merge split APKs + convert AAB to APK, extract APK from installed apps, diff 2 APKs + change API base URL.
- **SDK Compatibility Patcher** (Manifest + Patch): change minSdkVersion/targetSdkVersion/maxSdkVersion in AndroidManifest (show old vs new), check native lib ABI + permission changes across Android versions, warn when raising targetSdk; AI detects why an app won't install on newer/older Android and suggests safe SDK values, then applies + rebuilds + smoke-tests; "Target Android" picker (e.g. 8 → 14 or 14 → 8), before/after view, automatic backup of the original. Honest limit: changing SDK values doesn't guarantee the app runs perfectly — old APIs can crash on new Android, testing is needed.
- Plus v0.1.0 leftovers: full AXML decoding, smali patch execution, apksig signing, VPS server.

## Planned — v0.3.0 (approved)

Smali editor with mass find/replace, direct resource editing (strings/colors/images/layouts), live Frida hooks (root), logcat + crash analysis, security scanner with risk score, native `.so` viewer, WebView JS bridge + deep link finder, keystore manager (sign v1–v4 + signature check), batch patching, saved projects, custom user scripts, AI smali/Java explainer + patch suggestions, VPS queue for large APKs with completion notification, HTML/PDF report export. Plus **AI Porting Assistant**: when an app isn't supported on a target (Android version, ABI arm/arm64/x86, screen size, etc.), AI detects why, ports automatically (change SDK, add/remove ABI, adjust resources/density, patch APIs missing on the target), rebuilds + tests. Honest limit: porting within Android works; converting an Android APK into an iOS IPA automatically is NOT possible (totally different OS + APIs).

## Planned — v0.4.0 (approved)

`.so` → pseudo-C via VPS (Ghidra), ProGuard/R8 mapping deobfuscation, AI rename of obfuscated classes, original-vs-modified APK check (cert + hash vs Play Store), VirusTotal malware scan + suspicious SDK check, dynamic sandbox emulator, APKM/XAPK/split install, app downgrade, app+data backup (root), Unity/Unreal game asset extraction, il2cpp metadata dump, theme patching (dark mode/fonts/icon packs), automatic string translation, community cloud script store + ratings, PC companion mode via WiFi/Tailscale. Plus **UI Injector / Theme Injector** (Edit Resource + Theme Patch 41): restyle navbar (color, height, icons, position), sidebar/drawer (width, color, menu), toolbar, primary/accent colors, background, fonts, corner radius, forced dark/light, transparency, blur — by editing layout XML + colors.xml + styles.xml + drawables or injecting an overlay resource; before/after preview, ready-made presets (Dark Elegant, Glass, Neon, Minimal, etc.) + custom themes; AI suggests matching color/font combos, detects the APK's navbar/sidebar layouts, and generates themes automatically; one-tap backup + revert, smoke test after inject. Plus **AI Full Decompile/Recompile**: one-tap "Decompile All" + "Recompile All" — AI runs the whole decompile (resources + smali + manifest + assets) through recompile + sign with no manual steps, progress + log per stage. Honest limit: converting an Android APK into an iOS IPA automatically is NOT possible.

## Planned — v0.5.0 (approved)

Framework detection (Flutter/React Native/Xamarin/Unity) + framework-specific decompile, ReVanced-style patch presets per popular app, rebuild as a Gradle project from APK, built-in MITM proxy, SQLite + SharedPreferences viewer/editor (root), app data + OBB file explorer, LSPosed/Xposed module generator, visual smali diff, multi-dex merge/split, patch profiles saved for re-apply on APK updates, APK update check + patch-failure notification, GitHub script versioning integration, share decompiled project via link.

## Planned — v0.6.0 (approved)

Auto string decoder (Base64/Base64URL/Base32/Hex/URL/HTML entity/Unicode/JWT/ROT13/quoted-printable/gzip-base64/double-encode, mass decode, type labels, decode chains, tap-to-decode in viewer), smali string-decryption breaker (find + run decrypt methods), encoded-asset decoder, protobuf decoder, automatic network request/response decoding, API key pattern finder (AWS/Firebase/Google/Stripe/etc.), decode export to CSV/TXT, suspicious-string highlighting (URL/IP/token). Plus **Secret Finder** (strengthens items 7 + 63 + 67): scan strings/smali/resources/assets/native `.so` for salt keys, API keys (`AIza`/`AKIA`/`sk-`/`ghp_`/`xox-`/etc.), secret keys, tokens (Bearer/JWT), passwords, private keys, AWS/Firebase/Stripe/Google — showing file + line + masked value + type + confidence; AI Secret Finder catches patterns plain regex misses, explains what each key is for, how dangerous a leak is, and suggests rotation/removal; CSV/TXT export + viewer highlighting; own-app analysis/audit only, sensitive values masked by default in reports. Plus **JS Multi-Layer Decoder** (part of Auto-decode 58 + Analysis): find all JS files in the APK (assets, res, WebView, React Native bundle, etc.) with list + size + location; automatic multi-layer decoding (Base64/Hex/URL/Unicode/eval/JS packer obfuscators) applied recursively to the original code, showing the decode chain per layer + code per layer; AI reads decoded JS, explains each part in Bahasa Indonesia, finds API keys/URLs/tokens/HMAC, eval/WASM, secrets; the script can do the same without AI (decode + scan + export decoded JS). Limit: React Native Hermes bytecode needs a separate step (Hermes decompile).

## Planned — v0.7.0 (approved)

Replay signing (reproduce signature with a found key), hardcoded secret key/password finder, certificate pinning finder (pin SHA-256), custom crypto finder (XOR loops, manual RC4), crypto flow visualization (input → hash/HMAC → output). Plus **AI Assistant** (core, cross-version, AI-1–AI-20): auto-label components, framework+SDK detection, ads & tracker detection with explanations, crypto detection (Crypto Finder), encoding detection with confidence, risk score 0–100, smali explained in Bahasa Indonesia, obfuscated rename, class summaries, call graph + flows, decode all strings with explanations, string-encryption breaker, JWT/protobuf/gzip decoding with field explanations, Patch Advisor, smali patch generation, patch safety check, auto-fix for failed patches, per-APK AI chat with history, one-page report export (PDF/HTML), AI settings (provider, API key, economy mode / via VPS). AI needs an API key (entered in Settings) or goes via VPS — not claimed on-device.

## Planned — v0.8.0 (approved)

AI-33 AI debug rebuild (read error logs + suggest fixes), AI-34 Frida script generation, AI-35 step-by-step reverse-engineering tutor, AI-36 compatibility prediction, AI-37 open-source alternative app suggestions, AI-38 clone icon + name generation, AI-39 changelog summarized in plain language, AI-42 AI Crash Fix Loop (read logcat/stack trace, localize to smali file/method/line, explain cause in Bahasa Indonesia + tutor fix steps, propose + apply patch, rebuild + reinstall + smoke-test again, loop with a max-attempt limit until success, original APK backup always kept; max retry setting default 5x with 3/5/10 options in AI Settings; confirmation modes Auto / Ask-first (default) / Tutor-only, Ask-first for risky patches and Auto for low-risk fixes), AI Log Reader (part of AI-42 + Terminal Log: AI reads the whole Terminal Log — every patch/decompile/rebuild line, not just crash logcat — detects ERROR/WARN lines, localizes the cause to file/method/script, explains + proposes a fix; "AI Fix Error" button in the Terminal Log loops fix → rebuild → check new log until clean, following AI-42 max-retry + confirmation modes; AI answers questions about log lines from log context), Fix History Tracker (part of AI-42 + Terminal Log: AI saves the history of every fix applied per project — what error, which file/method, which patch, when, success/failure, logs before/after; "What Has Been Fixed" view with detail + revert; AI uses it to avoid repeating failed fixes and to answer "has this been fixed before?" / "which fixes already work in this APK?"; per-project history, exportable), AI-43 AI Agent Mode / AI Autonomous (user states a goal in plain language, AI finds every relevant location in the APK itself, applies all patches + decodes + bypasses in order, rebuilds + smoke-tests + fix-loops on crash, reports per step; AI tools: search code, read file, patch, decode, test; modes Auto / Ask-first per risky step (default) / Tutor; limits: max steps + max retries, original backup always kept). Plus **AI Structure Mapper**: full structure map (package → class → method, Activity/Service/Receiver/Provider, resources, assets, native libs); tap any node for a Bahasa Indonesia explanation of what it does, who calls it, and what it calls; end-to-end flow explanations (e.g. MainActivity → Login → API); per-method, per-file, and per-package summaries; generated app structure documentation.

## Planned — v0.9.0 (approved)

RevAPK web dashboard, desktop companion + Termux/PC CLI, auto-patch when an APK updates, APK library manager, team mode with sharing + comments.

## Planned — v1.0.0 (approved)

One-tap auto-backup + restore, one-tap "Clean this APK" (AI decides which patches are safe), install + launch smoke test, deep link + intent tester, rootless traffic capture (VPN service), smali debugger with breakpoints, OCR + media extractor, beginner tutorial mode, community script/patch ratings, cloud project backup + sync across phones, AI-40 (AI decides whether a patch needs backup), AI-41 (AI smoke-test analysis: why it crashed, which method).

## Planned — v1.1.0 (approved, Deep Reverse — advanced / root-only)

Memory DEX dump (packer unpacking), Frida deep hook of all methods in one class, native `.so` hooking via Frida Interceptor, taint tracking (IMEI/location → server), XREF + control flow graph.

## Planned — v2.0.0 (approved, Deep Reverse — advanced / root-only)

Live API monitoring, memory dump + heap analysis, automatic unpack + deobfuscation, symbolic execution, one-tap total anti-reverse bypass.

Honest note: items 86–95 need root + Frida + a heavy engine — advanced/root-only features, not for non-rooted phones, and mostly processed via the VPS/native engine rather than just UI.

## Planned — v2.1.0 (approved)

Memory keystore/key dump, Binder IPC hooking, automatic fuzzing, network replay, SQLCipher database decryption when the key is found, 60-second first-run behavior timeline, behavior comparison between two app versions, Magisk module generator from patches, internal sandbox (mini emulator), AI vulnerability finder with score.

Honest note: items 86–95 need root + Frida + a heavy engine — advanced/root-only features, not for non-rooted phones, and mostly processed via the VPS/native engine rather than just UI. Packer bypass + dump (DexProtector/Bangcle) is a priority sub-feature of items 86 + 93, with the same root + Frida limits (Android 8–14, not all packer versions guaranteed, for own-app analysis / security research).

## Planned — v2.2.0 (approved, Deep Reverse — multi-layer protection)

Protection Map: detect 6 protection layers (packer, obfuscation, anti-root/emulator/debug/tamper/signature, SSL pinning, native `.so` checks, server-side Play Integrity/SafetyNet) with a per-layer score + evidence. Chained bypass layer by layer (dump dex → deobfuscate → patch anti-checks one by one), test after each layer, AI helps order the steps and offers alternatives when one layer fails. Visual Protection Map UI with per-layer status (Detected / Bypassed / Failed) + per-layer bypass button. Honest limit: server-side checks (Play Integrity) cannot be guaranteed bypassable from the client alone.

Roadmap: v0.1.0 scaffold → v0.2.0 = items 1–15 → v0.3.0 = items 16–29 → v0.4.0 = items 30–44 → v0.5.0 = items 45–57 → v0.6.0 = items 58–65 + Crypto Finder → v0.7.0 = items 66–70 + AI-1–AI-20 → v0.8.0 = AI-33–AI-39 + AI Structure Mapper + AI-42 Crash Fix Loop + AI-43 AI Agent Mode → v0.9.0 = items 71–75 → v1.0.0 = items 76–85 + AI-40/41 → v1.1.0 = items 86–90 → v2.0.0 = items 91–95 → v2.1.0 = items 96–105 → v2.2.0 = Proteksi Berlapis-lapis (Protection Map + bypass berantai).

## Privacy & Security

RevAPK works on files you pick, on your own device. Nothing is uploaded in on-device mode. Only use it on APKs you own or have permission to modify.

## License

MIT — see [LICENSE](LICENSE).
