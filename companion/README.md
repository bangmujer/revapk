# RevAPK local toolchain

For APKs you own or are explicitly authorized to inspect/modify. This is a
desktop/Termux companion, not an Android embedded Java engine. It requires
Node.js 22+, a trusted Java runtime, locally installed apktool and optional
jadx, and Android SDK build-tools zipalign/apksigner. Configure absolute
executable paths, e.g.:

```sh
export REVAPK_APKTOOL=/path/to/apktool
export REVAPK_JADX=/path/to/jadx
export REVAPK_ZIPALIGN=/path/to/zipalign
export REVAPK_APKSIGNER=/path/to/apksigner
node companion/revapk.mjs doctor
node companion/revapk.mjs decode your-debug.apk new-project --java
```

The project keeps `original.apk` and its SHA-256, apktool's `decoded/` tree,
optional jadx `java/` output, and `project.json`. Make authorized source/resource
edits in the decoded project using your normal editor. This tool does not
generate security-control bypasses. Do not run decoded code or third-party
scripts. Run tools on trusted inputs in an isolated workspace/user; Java
tools are independent programs, not an OS sandbox.

To rebuild, provide your **own** keystore and alias. The password is read from
the environment, never command arguments, stdout, project records, or VPS.
Use a private terminal, enter passwords interactively rather than adding them
to shell history, and unset them afterwards:

```sh
read -rs REVAPK_KS_PASS; export REVAPK_KS_PASS
# Optionally set REVAPK_KEY_PASS if it differs.
node companion/revapk.mjs rebuild new-project rebuilt.apk my-release.jks my-alias
unset REVAPK_KS_PASS REVAPK_KEY_PASS
node companion/revapk.mjs verify rebuilt.apk
```

Rebuild copies the decoded project to a temporary workspace, builds, aligns,
signs v1/v2/v3 and verifies before writing to a new destination. It never
installs or executes APKs. Use optional `--v4` for APK Signature Scheme v4 sidecar generation and explicit verification. Valid signature does not guarantee runtime behavior or establish
the identity of a third-party publisher.

`node --test companion/test/*.test.mjs` exercises command orchestration using
mocked tools, ZIP validation, real HTTP queue, and provider payload redaction.
Real apktool/jadx/keystore integration must be validated on the operator's
configured machine. CI verifies the actual RevAPK build with Android
build-tools apksigner when available on the runner.

### Declarative resource variants

Use Python 3.11+ to apply a bounded profile to existing plain string, color
and dimension resources in your own decoded project. This keeps the original
project unchanged; it cannot edit smali, manifest, network or security config.

Example profile JSON:

```json
{"version":1,"edits":[{"type":"string","name":"app_name","value":"My test app","values":"values"}]}
```

```sh
python3 companion/resources.py new-project profile.json
python3 companion/resources.py new-project profile.json --output themed-variant
```

Dry run is default; output is a new variant project that can be rebuilt by
the local toolchain. Old project is the rollback. No images/layout/styles
editor or live theme preview yet.

### SDK/manifest variants and static structure

```sh
python3 companion/project_tools.py sdk new-project --min 26 --target 35
python3 companion/project_tools.py sdk new-project --target 35 --output sdk-variant
python3 companion/project_tools.py structure new-project --mapping my-own-mapping.txt
python3 companion/project_tools.py diff new-project sdk-variant
python3 companion/editor_gui.py
```

SDK editing understands the normal numeric `sdkInfo` block in apktool.yml
and keeps an existing manifest uses-sdk in sync. It rejects inconsistent or
unsupported formats and targetSdk decreases. It does not edit exported
components, permissions, security controls, or convert native ABIs. The
optional Tk desktop GUI exposes SDK and resource dry runs/variants, structure
and hash diff without executing application code. Python with Tk is needed;
GUI rendering has not been tested in headless CI.

The structure command maps declared methods, direct invoke instruction sites,
branch labels and resolved target lines from bounded decoded Smali files.
An optional supplied ProGuard/R8 mapping annotates original class names without
rewriting code. Virtual dispatch, reflection, exception edges, full CFG and
runtime call tracing are not implemented.

### Android App Bundle

Configure an installed, trusted bundletool wrapper and apksigner:
```sh
export REVAPK_BUNDLETOOL=/absolute/path/to/bundletool
export REVAPK_APKSIGNER=/absolute/path/to/apksigner
python3 companion/bundles.py inspect my-app.aab
read -rs REVAPK_KS_PASS; export REVAPK_KS_PASS
python3 companion/bundles.py convert my-app.aab universal.apk own.jks my-alias
unset REVAPK_KS_PASS REVAPK_KEY_PASS
```

Bundletool creates a universal APK with your own signing key. Temporary
password files are owner-only and removed; no password in arguments or report.
The resulting APK is verified before writing to a new output. This does not
merge arbitrary APK splits or include non-fused feature modules. The process
is unit-tested with synthetic archives and mocked tool invocations; real
bundletool compatibility must be verified on a configured machine.

### Developer-owned emulator smoke test

Use only an empty, disposable, isolated Android emulator with no personal
data or accounts. The command requires a signed debuggable build, an explicit
package and activity, and an exact emulator serial:

```sh
export REVAPK_ADB=/absolute/path/to/adb
export REVAPK_AAPT=/absolute/path/to/aapt
export REVAPK_APKSIGNER=/absolute/path/to/apksigner
node companion/revapk.mjs smoke my-debug.apk emulator-5554 com.example.test .MainActivity --disposable-emulator
```

Checks signature, APK package and debuggable status; refuses physical devices
and installed packages. Installs, launches, checks for a process, then removes
the newly installed test package. No root, hooks or data extraction. This is
an immediate smoke test, not a full sandbox or a guarantee of stability.
Mock orchestration tests cover success, failure/cleanup and occupied devices.
A real emulator has not been connected for this preview.

Apply an existing resource profile to up to 20 decoded projects:
```sh
python3 companion/batch_profiles.py profile.json project-a project-b
python3 companion/batch_profiles.py profile.json project-a project-b --output variants
```
All projects are prevalidated; variants are staged as a group. Source projects
are never overwritten. Batch supports only the same plain-resource allowlist,
not arbitrary executable patch scripts.


### Manual editing, CFG and portable projects

Work on a decoded project you own. Use a separate replacement file with
your chosen changes, and copy the expected hash from the open result.
Omitting --output previews only; variants never overwrite the original.

```sh
python3 companion/source_editor.py list new-project
python3 companion/source_editor.py open new-project smali/com/example/Main.smali
python3 companion/source_editor.py edit new-project smali/com/example/Main.smali replacement.smali --expect EXPECTED_SHA256
python3 companion/source_editor_gui.py
python3 companion/cfg.py new-project smali/com/example/Main.smali 'example()V' --dot
python3 companion/portable_project.py export new-project project.zip
python3 companion/portable_project.py import project.zip imported-project
```

For edits add `--output new-variant` after reviewing the preview. UI resource
XML and PNG are also supported. This is manual editing, not automated patches.
Portable files contain private APK/source material; only share intentionally.
Per-file SHA-256 verifies integrity, not the sender's identity.

### Native static analysis

```sh
python3 companion/native_analysis.py elf /path/to/owned/libexample.so
export REVAPK_GHIDRA_HEADLESS=/absolute/path/to/ghidra/support/analyzeHeadless
python3 companion/native_analysis.py ghidra /path/to/owned/libexample.so native-report.json --functions 10
```

ELF32/64 parsing is bounded. The optional Ghidra report requires a locally
installed trusted Ghidra and analyzes a selected ELF without executing it.
The Ghidra adapter is mock-tested, not verified against an actual installation.
Use an isolated non-root environment for third-party analysis tools.


### Optional v4 signing

Use the modern trusted Android SDK apksigner from the operator's local
build-tools. Append `--v4` to the rebuild command; or sign an already aligned
owned APK into a separate output. Same local keystore/password environment
as above. The APK and .idsig are verified before publishing either file.

```sh
node companion/revapk.mjs sign aligned-owned.apk signed.apk my-release.jks my-alias --v4
node companion/revapk.mjs verify signed.apk --v4
```

See [Android apksigner documentation](https://developer.android.com/tools/apksigner).
This does not make the APK an existing publisher's signed release.

### Selected media and OCR

```sh
python3 companion/media.py export owned.apk assets/example.png selected.png
export REVAPK_TESSERACT=/usr/bin/tesseract
python3 companion/media.py ocr selected.png ocr-result.txt --language eng
```

Export is explicit, one bounded media file at a time, and never overwrites.
OCR accepts a bounded PNG and installed Tesseract language data; text may
contain private information, so keep output local. No mobile OCR engine
is bundled. On the app, Proyek → editor source imports decoded Smali or
XML from the file picker and writes new variants.

### Observe a disposable emulator

Append `--observe 60` to the existing smoke command. The report includes
process-presence samples, whether JDWP transport was observed, and severity
counts from a bounded selection of PID-filtered log records. Raw logs are
not returned. This is mock-tested and not an interactive debugger.


### Private encrypted snapshot sync

Export a portable project with `portable_project.py` first. Owner-operated
worker must enable snapshot storage. Set the HTTPS base, **owner** token, and
a strong, distinct encryption secret (at least 24 characters) in a private
terminal environment, never in the repository. A random high-entropy key is
recommended. Keep a backup; lost encryption key means the snapshot cannot
be recovered. ZIP limit 32 MiB.

```sh
node companion/snapshot.mjs push project.zip
node companion/snapshot.mjs pull ENCRYPTED_SHA256 restored-project.zip
node companion/snapshot.mjs delete ENCRYPTED_SHA256
```

Pull verifies content address and GCM tag before creating a new file; use
portable_project.py import to check archive integrity and paths. No overwrite,
no automatic sync or live merge; server receives encrypted bytes and hash only.

### Interactive debug session

Start your own installed debuggable application on an empty/disposable
Android emulator. Configure trusted absolute REVAPK_ADB and REVAPK_JDB
(JDK) paths. From a private interactive terminal:

```sh
node companion/revapk.mjs debug emulator-5554 com.example.owned --disposable-emulator
```

The launcher verifies the package's debug flag, selects its single PID,
checks JDWP and allocates/removes only its own forwarding rule. It does
not install or execute APKs, set automated breakpoints, read app data, or
perform security-control bypasses. Interactive JDB is operator-controlled.

### Decoded manifest variants, slimming and bidirectional XREF

```bash
python3 companion/variants.py project --inspect
python3 companion/variants.py project --label "My test build" --package com.example.variant
python3 companion/variants.py project --remove-locale values-id --remove-density drawable-hdpi --keep-abi arm64-v8a --output new-variant
python3 companion/xrefs.py project 'Lcom/example/Main;->run()V' --depth 3 --direction both
python3 companion/xrefs.py project 'Lcom/example/Main;->run()V' --dot
python3 companion/editor_gui.py
```

The desktop GUI has a **Varian APK** tab and method XREF controls.
The manifest-only application-ID variant preserves existing component class
names and rejects providers, shared IDs, splits and package-dependent
manifest declarations. It does not refactor code/resources or guarantee
clone compatibility. Use a source-level application ID change for complex
projects. Resource slimming removes explicitly chosen single-qualifier
directories only if fallback definitions/files remain; retained ABIs must
contain every native library name. Byte savings are uncompressed estimates.
Rebuild and sign a new test APK, never overwrite the original. XREF is
a bounded static call-site explorer, not a runtime dispatch engine.

### APK set inspection, verified export and emulator install check

```bash
export REVAPK_AAPT=/absolute/path/to/aapt
export REVAPK_APKSIGNER=/absolute/path/to/apksigner
export REVAPK_ADB=/absolute/path/to/adb
python3 companion/splits.py inspect owned.apks
python3 companion/splits.py export owned.apks new-set
python3 companion/splits.py smoke owned.apks emulator-5554 com.example.debug --disposable-emulator
```

APKS/APKM/XAPK/ZIP with one base and unique split IDs. Export checks each
signature and requires equal package, versionCode and signer certificate
digests. It preserves each original APK and creates an SHA-256 manifest.
Multiple alternative device sets are rejected, not merged. Smoke installs
only an explicitly selected debuggable build on a local disposable emulator
where that package is absent, verifies package presence, and uninstalls.
No launch, downgrade, replacement, publisher trust or device-compatibility
guarantee. Android/iOS project tab also offers bounded local set inventory
and CRC-checked export (16 MiB per APK, 64 MiB total); signature consistency
is **not** checked on mobile. Use the desktop verifier for signing checks.

### Translation exchange and deep-link QA

```bash
python3 companion/translations.py template project values-id --output translations.json
# Fill each translation field; preserve source, sourceSha256 and placeholders.
python3 companion/translations.py apply project translations.json
python3 companion/translations.py apply project translations.json --output localized-project
python3 companion/intents.py inventory project
python3 companion/intents.py test emulator-5554 com.example.debug https://example.test/demo --disposable-emulator
```

The Tk GUI includes a translation workflow and manifest intent inventory.
Translation exchange is offline and does not generate translations: it
creates a new locale from explicitly supplied text, rejects stale sources
and changed supported format placeholders, and skips complex markup/plurals.
Existing locale directories are not overwritten. Deep-link inventory reports
declared filters, not effective domain verification. The test requires an
already installed owned debuggable package and a local disposable emulator;
only a synthetic, package-scoped VIEW URI without credentials/query/fragment
is accepted. It checks Android launch status, not application behavior.
