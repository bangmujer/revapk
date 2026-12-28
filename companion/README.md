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
installs or executes APKs. APK Signature Scheme v4 sidecar generation is not
implemented. Valid signature does not guarantee runtime behavior or establish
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
