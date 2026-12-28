# Status implementasi roadmap RevAPK

**Unreleased audit preview.** Tag/release tetap v0.1.0; tidak ada klaim
v2.2.0 selesai. Milestone di README/FEATURES/CHANGELOG adalah scope historis
yang disetujui. Hasil preview perlu lulus Flutter analyze, unit tests dan
build Android/iOS sebelum merge/rilis.

## Cakupan nyata

| Roadmap | Sudah tersedia dalam perubahan source | Belum selesai / batas |
| --- | --- | --- |
| v0.2.0 | AXML metadata read-only, SDK & ABI compatibility, permission & library, diff ZIP | AXML editor/re-encode, jadx/apktool/smali pipeline, signing, VPS, installed-app export, split/AAB, clone/slim |
| v0.3.0 | Native library list, heuristic configuration risk, pasted-log diagnostics, HTML/JSON report | PDF, full resource editor, root runtime tools, keystore manager, batch project workflows, AI porting, server queue |
| v0.4.0 | Hash and metadata comparison foundation | Ghidra, actual certificate verification, sandbox, official signature source, translations/themes, full conversion |
| v0.5.0 | Framework indicators for Flutter/RN/Xamarin/Unity/Unreal, DEX inventory | Framework-specific decompile, Gradle reconstruction, profile automation, project sharing |
| v0.6.0 | Manual bounded text decode chain and JS/bundle listing | Full formats/protobuf, decoded JS viewer, comprehensive audited redacted secret reporting |
| v0.7.0 | Static framework/SDK and configuration heuristic | AI service, crypto analysis, model-backed explanations/chat, AI patch advisor |
| v0.8.0 | Manifest components, DEX header counts, log categories + remediation suggestions | AI class/method mapper, actual AI provider, verified runtime crash fix loop |
| v0.9.0 | CLI scan/diff, offline multi-APK HTML dashboard | Live server/dashboard, update automation, library/team collaboration |
| v1.0.0 | Original backup automatically before rebuild, SHA-256 verified restore copy | Install/launch smoke test, debugger, OCR/media workflows, sync |
| v1.1.0 | Packer filename indicators and native library inventory | Dynamic unpack/instrumentation, XREF/CFG |
| v2.0.0 | Static evidence foundation only | Runtime/heap/symbolic engines; no anti-reverse bypass |
| v2.1.0 | Imported-log first-minute timeline and count comparison | Live behavioral sandbox/fuzzing and other runtime engines |
| v2.2.0 | Visual six-layer Protection Map, evidence, score and validation advice | Full static analysis, runtime/backend verification; no chained or per-layer protection bypass |

## Safety and correctness

- Only operate on APKs the user owns or is authorized to audit.
- Reads selected APKs without extraction during audit; no execution, hooks,
  key dumping, automated bypass, network replay or external upload.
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
  log, not necessarily first app launch. No AI or monitoring is invoked.
- Restore creates a separate hash-verified copy, never overwrites the source.
- Native ZIP extraction uses an empty unique workspace, canonical path
  checks and 1 GiB expanded limit. Output is still unsigned.
- AI/API integration, signing, and VPS execution stay visibly unavailable.

## Next milestones and acceptance gates

1. Verify preview with synthetic fixtures in CI, real self-owned sample APKs
   across supported Android/iOS versions, malformed ZIPs, large APKs.
2. Build a reproducible authorized-input decompile/rebuild/sign pipeline with
   user-supplied keys stored securely, apk signing verification, backups,
   an isolated worker and explicit output validation.
3. Implement safe editing, project persistence, deeper parser and report
   workflows; use a test fixture and document dependencies for every feature.
4. Integrate optional authenticated VPS worker and opt-in AI explanations
   with redaction, consent, quotas, and non-execution defaults.
5. Validate dynamic behavior using developer-owned debug builds and approved
   test instrumentation; keep protection controls intact. Treat server-side
   validation as a backend test requirement, not a client-side override.

Keep unreleased feature labels until corresponding integration tests pass.
