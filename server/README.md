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

## Private team review and deployment

Optionally set `REVAPK_REVIEW_DIR` to a writable private state directory and
`REVAPK_REVIEW_TOKEN` to a **different** random 32–256-character token.
Auth scope: review token may only list/add review notes by SHA-256, not
access audit jobs/AI or delete notes. Operator token may also delete reviews.
All review token holders can read or add notes for a known hash; author names
are self-reported. Single-team, single-process use only. Maximum 100 notes
per APK, 1000 total, 1000 characters per note. Notes persist to local disk;
back up and delete them according to your team's retention policy.

- GET /v1/reviews/:sha256 — list notes.
- POST /v1/reviews/:sha256 — JSON object with author and text strings.
- DELETE /v1/reviews/:sha256 — operator only; delete all notes for that hash.

In RevAPK select Audit APK → Review tim privat; enter worker HTTPS URL and
review-only token. Explicit requests send the hash and manually entered
notes, not APK, decompiled source or log contents. Never write secrets in notes.

Linux deployment templates are in `server/deploy`. Adapt paths to your host;
create dedicated non-root user/group `revapk`; install Node 22+ at
`/usr/bin/node`, Flutter at `/opt/flutter`, and a trusted checkout at
`/opt/revapk`. Install dependencies as the service user, with HOME
`/var/lib/revapk` and write access to its build cache during setup. The deployed
service root should be read-only to the worker. If Dart requires updating the
package cache at runtime, prewarm it before tightening the service; verify
with the target host. Copy environment template to
`/etc/revapk/worker.env` (root-owned mode 0600) and configure real tokens
privately. Install the systemd unit in /etc/systemd/system and validate it with
`systemd-analyze verify` on the host. Install Caddy 2.10+ with a real DNS hostname
and certificate, adapt/validate the supplied Caddyfile; no raw app port exposure.
Start only after configuration. Verify without uploading APK:

```sh
# Load token privately (never place real credentials in the repository).
export REVAPK_HEALTH_URL=https://your-worker.example
node server/deploy/health.mjs
```

No VPS was provisioned by this repository. Real server, HTTPS, Caddy, process
quotas and AI provider acceptance must be tested on the operator's host.


## Owner-only encrypted project snapshots

Configure optional REVAPK_SNAPSHOT_DIR to a private writable state directory
(e.g. /var/lib/revapk/snapshots). Owner token only, review-only token excluded.
Enable HTTPS as above. Snapshot endpoint is immutable, max eight encrypted blobs
of 32 MiB (+ envelope) each. The desktop client encrypts with AES-256-GCM
before upload, verifies SHA-256 and authenticates decrypted bytes on pull.
The operator must set quotas, retention and backups. Store the encryption
secret privately on the client; the worker does not need it.

- PUT /v1/snapshots/:sha256: application/octet-stream, content-length required.
- GET /v1/snapshots/:sha256: ciphertext, not original ZIP.
- DELETE /v1/snapshots/:sha256: explicit owner deletion.

No public link sharing, source merging, multi-tenant storage, or automatic
uploads. Deployed VPS/TLS acceptance remains pending.
