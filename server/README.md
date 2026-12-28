# RevAPK optional private VPS worker

Node 22+, Flutter/Dart matching `pubspec.yaml`, and an authorized operator.
The service provides **static audit jobs**, not remote shell, signing,
decompile or APK execution. Local CLI companion handles decode/rebuild/sign.

## Run privately

From the repository, install Flutter dependencies and configure an absolute
Dart executable and a random private token. Example:

```sh
flutter pub get
export REVAPK_DART=/absolute/path/to/dart
export REVAPK_TOKEN="$(node -e "console.log(require('crypto').randomBytes(32).toString('hex'))")"
export REVAPK_PORT=8787
node server/index.mjs
```

Keep the token private; provide it securely to your own RevAPK app session.
Server binds **127.0.0.1** only. Put an HTTPS reverse proxy on a domain you
control, strip the external path prefix if using one (e.g. `/revapk`), forward
`Authorization`, limit request body to 64 MiB, set request timeouts, do not log
authorization or bodies. Run as a dedicated non-root OS account/container with
disk and process quotas. Do not expose the loopback port directly. This
repository does not deploy or provision an existing VPS/domain.

The app's Proyek → Audit lewat VPS prompts before uploading, validates HTTPS
and refuses redirects. Token is session-only. Queue allows 8 jobs, one audit
at a time, with time/output/ZIP limits. Raw input is deleted when analysis
ends. Completed static reports are in-memory for up to one hour; users can
delete them sooner. Process crash may leave a local temp folder, which the
operator must clean. Do not use this single-owner worker as a multi-tenant
public service.

## Optional AI

Server operator may configure a trusted **HTTPS OpenAI-compatible chat
completion endpoint**, model and provider key:

- `REVAPK_AI_ENDPOINT`: complete provider endpoint URL.
- `REVAPK_AI_MODEL`: enabled model identifier.
- `REVAPK_AI_KEY`: provider key, server environment only.

No provider call is made until an explicit **Jelaskan dengan AI** request
after audit completes. Only allowlisted aggregate values are sent:
SDK, booleans, framework names, counts and layer scores. Filename, package,
SHA-256, source, raw log, credential values and evidence strings are excluded.
The result is a non-executing explanation, not a patch or runtime finding.
No model is bundled and provider availability/compatibility is deployment-
dependent. An explanation is cached per job and topic to limit repeated paid calls. Topics: overview, compatibility, structure, configuration and validation. The DEX structure counts and public API category counts are also allowlisted; no source or raw identifiers are sent.

## API

All routes require `Authorization: Bearer <REVAPK_TOKEN>`.

| Method | Path | Behavior |
| --- | --- | --- |
| GET | /v1/health | Capabilities |
| POST | /v1/jobs | Raw APK, Content-Length and APK MIME required |
| GET | /v1/jobs/:id | Status/result |
| POST | /v1/jobs/:id/explain | Optional aggregate model explanation (empty body) |
| POST | /v1/jobs/:id/explain/:topic | Optional explanation for a fixed topic (empty body) |
| DELETE | /v1/jobs/:id | Delete queued/completed report |

Testing: `node --test companion/test/*.test.mjs`.
