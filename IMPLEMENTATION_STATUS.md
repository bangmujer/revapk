# Status implementasi roadmap RevAPK

**Unreleased localization, intent inspection, APK variant, split-set, XREF, native DEX, OCR, encrypted snapshots and debugger preview.** Tag/release tetap v0.1.0; tidak ada klaim
v2.2.0 selesai. Milestone di README/FEATURES/CHANGELOG adalah scope historis
yang disetujui. Hasil preview perlu lulus Flutter analyze, unit tests dan
build Android/iOS sebelum merge/rilis.

## Cakupan nyata

| Roadmap | Sudah tersedia dalam perubahan source | Belum selesai / batas |
| --- | --- | --- |
| v0.2.0 | AXML metadata, SDK/ABI, permission/library, diff ZIP; desktop apktool/jadx decode/rebuild/align/sign/verify; decoded SDK editor (CLI/Tk), AAB to universal APK with bundletool; local export of visible debuggable installed apps (base and splits separately) | General binary manifest re-encode on mobile (decoded XML SDK editor available), complete on-device binary resource decoding/rebuild (bounded developer DEX roundtrip now implemented), general installed-app export, arbitrary split merging; bounded desktop manifest-only application-ID/label variants and fallback-checked locale/density/ABI slimming implemented; complex clone and actual rebuild acceptance pending |
| v0.3.0 | Native inventory/ELF header, search/filter APK entries, sequential mobile batch static audit with JSON export; logs and HTML/JSON/PDF; authenticated VPS queue; desktop own-keystore signing, plain resource variants via CLI/Tk and batch resource variants | Manual decoded Smali/XML editor also available on mobile, desktop v4 signing and sidecar verification available; full project/visual editors, runtime instrumentation (interactive JDB launcher implemented), arbitrary batch mutation, deployed server and AI porting |
| v0.4.0 | SHA-256 comparison, certificate verification via apksigner, class annotations from supplied R8 mapping; local full decode/rebuild toolchain, resource theme profile variants | ELF section/symbol/dependency analysis and optional Ghidra wrapper (real Ghidra not tested); sandbox, official publisher certificate verification, theme injection, automatic translation/AI automation (manual translation exchange implemented); signed split-set export and disposable debug emulator install helper implemented (mock tests), real split acceptance pending |
| v0.5.0 | Framework markers, DEX header and class/method-ID inventory, reusable resource profiles, decoded project SHA-256 file diff | Framework-specific decompile, Gradle reconstruction, profile automation, live multi-user synchronization (encrypted whole-project ZIP snapshots and private review notes implemented) |
| v0.6.0 | Text decode chain with explicit local CSV/TXT export, Base32/HTML/quoted-printable/gzip/JWT, protobuf wire structure, JS listing, redacted credential indicator counts | Multi-layer JS analysis (bounded text and PNG preview available), schema-based protobuf, execution of decrypt routines, security code flow |
| v0.7.0 | Static framework/SDK, config scoring, crypto public API reference categories, configurable opt-in aggregate AI explanations by five audit topics | Full AI assistant, crypto flow and actual runtime validation, per-code chat and patch advisor |
| v0.8.0 | Manifest components, DEX class/method ID references, static direct Smali invoke sites and method declarations, class names from supplied mapping; static per-method CFG/DOT, local crash triage, logs and optional aggregate explanations | Virtual dispatch/reflection/full call graph, AI source analysis, verified crash fix loop and autonomous agent |
| v0.9.0 | CLI, HTML dashboard, local hash backup library, VPS job API | Public/multi-tenant dashboard, update automation, per-user identities/live merge (private reviews and encrypted project snapshot sync implemented) |
| v1.0.0 | Automatic original backup and SHA-256 restore copy; opt-in desktop smoke-test orchestration on disposable emulator for a signed debug build (mock tests only) | Real emulator acceptance pending new device runner, interactive JDB launcher and scoped deep-link tester mock-tested, native OCR implemented Android/iOS pending real device test, snapshot sync tested over local HTTP |
| v1.1.0 | Packer filename indicators, native ELF and DEX metadata; static direct invoke cross-references and labelled branch references | Dynamic instrumentation, complete XREF and runtime resolution (intraprocedural CFG and bounded bidirectional declared invoke traversal available) |
| v2.0.0 | Static evidence foundation and local developer toolchain | Runtime/heap/symbolic engines; no anti-reverse bypass |
| v2.1.0 | Imported-log first-minute timeline and comparison, static credential count indicators | Live behavior sandbox/fuzzing and other runtime engines; no key dump |
| v2.2.0 | Visual six-layer map, static evidence, extra reference tables, validation advice, local per-hash manual validation checklist, structured crash triage | Actual runtime/backend verification; no chained/per-layer security-control bypass |


## Localization and intent inspection acceptance
- Offline translation templates and new-locale import with source hashes,
  placeholder checks and original preservation; CLI and Tk. No model provider,
  automatic translation, plurals or rich markup handling.
- Decoded manifest intent-filter/deep-link inventory and explicit package-
  scoped VIEW launch for an owned installed debug app on a local disposable
  emulator. Mock-tested; actual emulator launch and domain verification pending.

## Variant, split archive and XREF acceptance
- Desktop `variants.py` and Tk companion GUI provide application label/simple
  manifest-only application-ID variants, plus fallback-checked locale/density/ABI
  slimming. Original project and backup retained. Not a DEX/resource refactor;
  complex clones and real rebuilt APK acceptance remain pending.
- Desktop `splits.py` inventories APKS/APKM/XAPK/ZIP, exports intact signed
  APKs after checking package/version/signer consistency and optionally
  checks install/cleanup of an owned debug set on a disposable local emulator.
  Tool invocations are mock-tested; multiple device sets are rejected and
  split files are not merged. Mobile review/export is bounded and does not
  verify signatures.
- `xrefs.py` and Tk UI traverse incoming/outgoing declared invoke sites, handle
  cycles, report external/ambiguous targets and export DOT. No runtime
  resolution or full interprocedural symbolic analysis.
- Prior commit `c0d9992` passed Android and unsigned iOS builds, actual v4
  signature verification and two Android 15 emulator tests (Smali and OCR).
  This revision requires its own CI acceptance.

## Native DEX, OCR, encrypted snapshot and debugger acceptance status

- Android developer workspace uses embedded Google Smali/baksmali. For a
  selected **developer-owned debuggable APK** (128 MiB cap), it disassembles
  one ordinary DEX (8 MiB, 2500 classes; bounded ASCII class paths), supports
  manual editing of one Smali file, assembles the selected DEX, and repacks
  a new unsigned APK preserving other entry contents. Original backup and
  selected source SHA-256 checked, class set preserved; compiled AXML and
  resources are not rewritten. Explicit PKCS#12 signing via apksig and
  verification produce a separate output; installation/runtime proof pending.
- Android bundled Latin OCR and iOS Vision OCR for selected PNG/JPEG (2 MiB,
  up to 8 million pixels); no image uploads. New Android instrumented tests
  generate their own text image and own Smali fixture. CI includes actual JVM
  Smali roundtrip and a separate emulator acceptance workflow; real results
  must be checked on the exact commit. iOS physical OCR test pending.
- Owner-only encrypted ZIP snapshot push/pull/delete, 32 MiB plaintext limit,
  eight immutable encrypted snapshots per configured worker. AES-256-GCM
  and scrypt-derived key; server never receives plaintext or encryption key.
  Local HTTP and tamper/wrong-key tests passed; real VPS TLS not configured.
  No live merge, conflict resolution, automated sync or mobile snapshot UI.
- JDB interactive launcher checks a disposable emulator, debuggable named
  app, exact PID and its JDWP transport; removes its own temporary forward.
  Test uses mocks; requires local adb/JDK and a running owned debug app.
- Earlier commit (6ed05ac) passed APK build, unsigned IPA, desktop/VPS and
  actual v4 signing/verification on CI; newer engine commit must be retested.

## Mobile editing, signing and private review acceptance status

- Mobile decoded Smali/XML editor supports manual find/replace, single changed-range
  preview, numeric existing uses-sdk fields and SHA-256-checked independent copies.
  This earlier standalone editor does not assemble Smali or rewrite binary AXML; use the new bounded Android DEX workspace for selected debug APKs.
- Optional desktop v4 signing and verification require an actual modern
  apksigner; mock tests cover sidecar creation, rejection and overwrite protection.
  CI includes a disposable-key v4 check on a copy of the built RevAPK APK.
- Selected media export on mobile and desktop, with ZIP size/CRC checks and
  original-file preservation. Filename extension does not authenticate media.
  Tesseract OCR of a synthetic text PNG passed locally; other languages
  require installed language data. New Android/iOS native OCR is covered above.
- Private team notes synchronize by APK SHA-256 over operator-controlled HTTPS.
  Separate review token cannot access audit jobs. Persistent bounded store
  supports concurrent append and owner deletion, verified by HTTP tests.
  Author names are self-reported; no public sharing, account roles, or source sync.
- systemd/Caddy/environment templates and HTTPS health command provided;
  deployment on a real VPS remains pending operator configuration.
- Optional emulator observation samples process presence, JDWP presence and
  log severity counts, not raw log contents. Mock-tested; real emulator pending.
  This is not an interactive debugger, behavior sandbox or security verification.

## Source editing and deeper analysis acceptance status

- Manual source editor opens selected decoded Smali, UI XML or PNG, verifies the
  expected original SHA-256, provides a text diff/metadata preview and creates
  a separate variant without modifying its input. CLI tests use synthetic
  projects; Tk GUI requires a desktop display.
- Local static Smali CFG includes conditional, unconditional, switch,
  fallthrough and conservative exception edges; missing targets are reported.
  It is intraprocedural, not a complete runtime call graph.
- Portable ZIP projects preserve original APK and decoded/source trees and
  validate per-file hashes and paths on import. Archives may contain private
  source; hashes verify integrity, not authorship. No automatic upload.
- Native ELF analysis is tested with a compiled fixture. Optional Ghidra
  wrapper is mock-tested; a trusted configured Ghidra installation is required.
- Mobile bounded text/JS/PNG preview does not execute scripts or HTML, and
  masks known credential patterns. Crash triage provides local rule-based
  guidance, not a proven fix. Flutter tests and build are required.
- Private worker provides five opt-in AI topic explanations and caches per
  job/topic. Provider payload tests use a mock; real provider and VPS are not
  configured or deployed.

## Earlier toolkit preview acceptance status

- Python SDK variant, resource/batch resource variant, static Smali map, hash diff and AAB
  wrapper have synthetic tests; external bundletool/apktool and Tk GUI need
  real-machine verification. AAB conversion accepts only an owned original
  bundle with an operator-provided key; arbitrary split merging is not enabled.
- Node smoke-test orchestration is covered by mock tests. It requires a
  disposable Android emulator and signed debug build and does not run until
  explicitly invoked. Not a full behavior sandbox.
- Mobile batch scanning, ZIP inventory, decoder CSV/TXT export, developer debug APK export and per-hash manual validation checklist
  have source implementation; Flutter analysis/tests and Android/iOS builds
  must pass for the current commit.
- Android developer APK export lists visible launchable debug packages only; no QUERY_ALL_PACKAGES permission, root, app-data backup or split merging. Device validation is pending.
- Manual validation outcomes are user-recorded, not RevAPK-proven. No secret
  dumping, automated security-control bypass or untrusted code execution.

## Safety and correctness

- Only operate on APKs the user owns or is authorized to audit.
- Reads selected APKs without extraction during audit; no execution, hooks,
  key dumping, automated bypass or network replay. VPS upload is explicitly
  opt-in over HTTPS to an operator-configured private worker.
- Manifest support is metadata extraction from compiled AXML, not a text
  serializer or editor. Resource references are not resolved. Malformed or
  unsupported parts are reported rather than fabricated.
- ZIP limits: ordinary single-disk ZIP, no ZIP64, 30,000 entries, 24 MiB
  index, 16 MiB maximum entry read, audit manifest/DEX 8 MiB per entry and
  48 MiB total. Large DEX is skipped with an explicit warning.
- Diff checks central-directory CRC and size, not content authenticity.
- Protection score measures strength of limited static markers; 0 means
  unverified, not absent. Native library presence is not a native check;
  Play Integrity/SafetyNet references do not prove server enforcement.
- Configuration risk score is 25 per explicit indicator (debuggable,
  cleartext, backup, install-package permission), capped 100; not a malware
  verdict, exploitability assessment, or full security audit.
- Log comparison is over the first 60 seconds of the supplied timestamped
  log, not necessarily first app launch. No AI or monitoring is invoked by local log comparison or crash triage.
- Restore creates a separate hash-verified copy, never overwrites the source.
- Native ZIP extraction uses an empty unique workspace, canonical path
  checks and 1 GiB expanded limit. Native on-device output is still unsigned;
  desktop companion signs with the supplied keystore.
- Desktop signing is external-tool based (v1/v2/v3 plus optional v4 sidecar; explicit verification required).
  Worker is implemented but not deployed. An optional model endpoint receives
  allowlisted counts only, after explicit consent. No model or key bundled.

## Next milestones and acceptance gates

1. Verify preview with synthetic fixtures in CI, real self-owned sample APKs
   across supported Android/iOS versions, malformed ZIPs, large APKs.
2. Verify the new desktop pipeline with real installed tools and a test
   keystore, then implement the remaining authorized edit/port workflows.
3. Implement safe editing, project persistence, deeper parser and report
   workflows; use a test fixture and document dependencies for every feature.
4. Deploy the optional authenticated VPS on an operator-approved HTTPS host,
   validate opt-in AI provider and service quotas with controlled test data.
5. Validate dynamic behavior using developer-owned debug builds and approved
   test instrumentation; keep protection controls intact. Treat server-side
   validation as a backend test requirement, not a client-side override.

Keep unreleased feature labels until corresponding integration tests pass.
