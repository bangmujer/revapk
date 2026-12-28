# BUILDING — RevAPK developer guide

How the source code is structured, and how to add a feature without
breaking the rest. (User-facing docs: `README.md`, `FEATURES.md`,
`CHANGELOG.md` — update them in the same change, per the
documentation-follows-features rule.)

## Structure map

```text
lib/
  main.dart                  Thin entry point only — calls RevApkApp.
  src/
    app/
      app.dart               Root widget (MaterialApp + shared AppState).
      app_theme.dart         Dark modern theme (navy + cyan).
      home_screen.dart       5-tab shell: Proyek, Patch, Rebuild, Riwayat,
                             Pengaturan.
    core/                    Shared by every feature. Features import core;
                             core never imports features.
      models/
        apk_info.dart        ApkEntry + ApkInfo (ZIP entry, APK identity).
        patch_script.dart    The 7 v0.1.0 patch scripts (staged).
        project_record.dart  One history entry.
        log_entry.dart       One Terminal Log line + level.
        roadmap_feature.dart Every approved feature (1–105 + AI-1–AI-43).
      engine/
        apk_engine.dart      Dart side of the native engine (MethodChannel
                             revapk/engine) + pure-Dart ZIP fallback.
      state/
        app_state.dart       Shared ChangeNotifier: picked APK, staged
                             scripts, rebuild, history, settings.
                             Terminal log lives in the LogStore mixin.
      utils/
        constants.dart       App-wide constants — no magic strings/numbers.
        format_utils.dart    Human-readable sizes.
        hash_utils.dart      SHA-256 helpers.
        decode_utils.dart    Encoding detection + Base64/Hex/ROT13/JWT…
    features/                One folder per feature area. A feature imports
                             core + its own files only — never another
                             feature's internals.
      apk_info/              projects_tab.dart (pick APK, info, ZIP tree,
                             manifest card).
      patches/               patch_tab.dart + patch_registry.dart
                             (scripts 1–105 + AI, single source of truth).
      rebuild/               rebuild_tab.dart + signer.dart
                             (apksig signing — v0.2.0, interface only).
      history/               history_tab.dart + history_store.dart
                             (SharedPreferences).
      settings/              settings_tab.dart + settings_store.dart
                             (mode on-device/VPS, server URL)
                             + api_key_store.dart (AI provider + API key).
      terminal/              terminal_log_view.dart + log_store.dart
                             (Terminal Log UI + state mixin).
      decompile/             decompile_service.dart
                             (interface only — engine is v0.2.0).
      ai/                    ai_service.dart (modes + max retry),
                             structure_mapper.dart (v0.8.0 model),
                             crash_fix.dart (AI-42 settings + FixRecord).
    widgets/
      app_chip.dart          Shared pill chip (target / risk / category).
android/app/src/main/kotlin/com/bangmujer/revapk/
  MainActivity.kt            Thin activity — registers the MethodChannel
                             and delegates to the engine.
  engine/
    ApkEngine.kt             listZipEntries / getApkInfo / unzipToCache /
                             rezipApk (real implementations, not stubs).
    ZipUtils.kt              ZIP read/write helpers used by ApkEngine.
    ManifestParser.kt        Package info via PackageManager
                             (getPackageArchiveInfo).
test/
  widget_test.dart           Smoke test — home tabs render.
  core/decode_utils_test.dart  Unit tests for decode utils.
  features/patch_registry_test.dart  Registry + roadmap counts.
```

## Audit preview additions

- `lib/src/core/audit/`: bounded ZIP reader, compiled-manifest reader,
  shared static scanner, backup/report files, offline log diagnostics and
  roadmap status.
- `lib/src/features/audit/`: audit, compatibility, Protection Map, report
  actions, decoder and pasted-log comparison UI.
- `tool/revapk.dart`: local CLI `scan`, `diff`, `dashboard`.
- `test/core/apk_audit_test.dart`: synthetic ZIP/AXML/DEX fixtures, static
  detection, comparison, path rejection and log timeline.
- PR checks run Flutter analysis and tests before builds. The release job
  is restricted to main and never publishes from PRs.

## Extended preview

- `companion/`: Node local desktop decode/rebuild/sign/verify toolchain.
  Configure trusted external executables as documented there.
- `server/`: Node loopback VPS audit worker with authenticated bounded
  queue and opt-in AI aggregate explanation. Requires operator deployment.
- `lib/src/core/vps/`: HTTPS, session-only upload/poll/delete client.
- `lib/src/core/audit/{dex_structure,extended_audit,pdf_report}.dart`:
  bounded extra static parsers and PDF summary.
- `node --test companion/test/*.test.mjs`: synthetic toolchain, queue and
  privacy contract tests. The APK build also runs a real signature check.

## Rules

- **One responsibility per file, ~300 lines max.** If a file grows past
  that, split it (extract a service, a widget, or a mixin like `LogStore`).
- **Every file starts with a doc comment** (what it is + what it owns)
  and every public function has a comment.
- **Low coupling:** features talk through `core/models` + service
  interfaces, never by importing another feature's files.
- **No magic strings/numbers:** put them in `core/utils/constants.dart`
  (`AppConstants`) and use the constant everywhere.
- **Honest labels:** anything not implemented yet is a documented
  interface/stub with its version (`v0.2.0`, `v0.8.0`…) — never claim a
  feature works before it does.

## Adding a new feature

1. Create `lib/src/features/<name>/` with its service + UI files
   (1 file = 1 responsibility, doc comment on top).
2. If it is a patch/roadmap item, add it to `core/models/roadmap_feature.dart`
   and (when it becomes executable) to `features/patches/patch_registry.dart`.
3. If it needs a new constant, add it to `core/utils/constants.dart`.
4. Add a test under `test/` for the feature (unit test for logic,
   widget test for UI).
5. Update `FEATURES.md` + `CHANGELOG.md` + `README.md` in the same change.
6. Run `flutter analyze --no-fatal-infos` (must exit 0) and
   `flutter test` (must pass) before pushing. CI runs both on every push.

## Build

```sh
source ~/development/flutter-env.sh   # Flutter 3.47.7 + JDK 17 + env fixes
flutter analyze --no-fatal-infos      # plain analyze treats info lints as fatal
flutter test
flutter build apk --release           # one build at a time (Gradle journal lock)
```

Verify the APK from disk, never from the log alone:

```sh
ls -la build/app/outputs/flutter-apk/app-release.apk
sha256sum build/app/outputs/flutter-apk/app-release.apk
```
