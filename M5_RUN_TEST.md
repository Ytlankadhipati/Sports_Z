# SportsZ — Member 5 (Ruchita): local run and test

This is an updated copy of the uploaded `Sports_Z-main` repository. The original is unchanged. The M5 screens and API routes are connected to the existing app, and a separate loopback-only demo is provided so you can test without Firebase credentials or a MongoDB server. The demo uses mongomock in memory, synthetic users and temporary storage. It is NOT a production login or real verification system. Do not upload real identity documents. All demo records are lost when the demo server exits.

## A. Run M5 alone on Windows (recommended first)

Extract the ZIP and open the extracted `Sports_Z-main` folder in VS Code. Use PowerShell terminals. Python 3.11 or 3.12 is recommended. Existing Flutter SDK constraint is Dart ^3.13.4, and the existing lockfile specifies Flutter >=3.47.0; check `flutter --version` and use the team's compatible SDK. New packages must be resolved by `flutter pub get` (lockfile has not been regenerated here).

Terminal 1 (backend):
```powershell
cd backend
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-m5-demo.txt
.\.venv\Scripts\python.exe -m pytest -q tests/test_m5_policy.py tests/test_m5_demo_api.py
.\.venv\Scripts\python.exe -m uvicorn m5_demo:app --host 127.0.0.1 --port 8000
```
Keep this terminal running. Open http://127.0.0.1:8000/docs to use Swagger. Every protected endpoint in the demo accepts `X-Demo-User` as a header: `athlete`, `other` or `admin`. Only use these identities in `m5_demo`, never the main app. If you want to test MP4, install ffmpeg/ffprobe and ensure `ffprobe -version` works in PowerShell. PNG/PDF testing does not require ffmpeg.

Terminal 2 (Flutter): open a fresh terminal at the extracted project root:
```powershell
cd client
flutter doctor
flutter pub get
flutter test test/m5
flutter run -d chrome -t lib/main_m5.dart --dart-define=API_BASE_URL=http://127.0.0.1:8000
```
The M5 landing page has Performance, Achievements, Media & Evidence, Documents and Verification. For the normal SportsZ app use `flutter run -d chrome -t lib/main.dart` after configuring the team backend and Firebase (see section C).

## B. Manual end-to-end checklist

1. Performance: Add sport ID `athletics`, metric key `100m_time`, value `12.5`, unit `s`, note `Demo run`. Add another record with value `12.0`; open a record, select P11 Metric history. In Swagger `GET /v1/me/metric-bests`, the best should be 12.0 (lower is better).
2. Achievements: Add `Demo medal`, description `Synthetic record`, sport `athletics`; open P13 and edit. Delete only if unverified and not under review.
3. Media: tap Upload (P18), choose `m5_test_files/demo_image.png`, upload and confirm. Open P19, view image, P20 edit title/description, refresh. MP4 uses ffprobe and an in-app player; upload a synthetic MP4 only if you have ffprobe.
4. Documents: tap Upload (P22), select `m5_test_files/demo_certificate.pdf`, upload and confirm. Open P23, download or edit before review. The demo marks `scan_status=demo_unscanned` deliberately.
5. Verification: tap Request (V03), select domain `document`, choose the confirmed test PDF and submit. Open V04 to see `pending` and the history. In Swagger, `GET /v1/me/verification` with `X-Demo-User: athlete`; copy the request public_id.
6. As `admin` in Swagger, `POST /v1/admin/verification/{pid}/decide` with `{"decision":"needs_info","reason":"Please add a note"}`. Refresh V04; tap V05 Resubmit, add note, submit. Then admin can submit `{"decision":"verified","reason":"Synthetic test reviewed"}`. Refresh and check status history; document target should now have `verification_status=verified`.
7. Negative tests: confirm without uploading (409); attempt another owner's resource using `other` (404); invalid file extension/type (422); try an admin decision as `athlete` (403); tamper with signed download URL (403); duplicate open verification request (409). The supplied API tests automate these cases.

## C. Integration with normal SportsZ (after demo)

Use the team's existing `.env`, Firebase Admin service account (outside Git) and configured MongoDB. The original repo does not supply them. For main app dependencies, use the team's working environment and `python -m pip install -r requirements-m5.txt`. The new upload service requires a signing secret at least 32 characters; generate one locally, never commit it. For actual scanning configure ClamAV; scanning fails closed when unavailable. The optional `compose.m5.yml` includes a local Mongo replica set, private MinIO and ClamAV. It does not replace Firebase. `backend/.env.m5.example` lists settings; never paste real credentials into the repo. For compose, set `M5_MINIO_ACCESS_KEY` and `M5_MINIO_SECRET_KEY` in your PowerShell shell and run `docker compose -f compose.m5.yml up -d` from project root. Check `docker compose -f compose.m5.yml ps`; wait for ClamAV signatures to finish downloading. Set appropriate ClamAV stream/file size limits for 50 MB uploads. Install FFmpeg on the host (`ffprobe` on PATH). Configure the backend environment; then from backend run `python -m uvicorn main:app --host 127.0.0.1 --port 8000`. For production use HTTPS, real credentials, proper network policies, scanner sizing and review of privacy/authz.

## D. Implementation and limitations (not a production-completion claim)

- Evidence and verification were partially implemented in the uploaded `sports_record` module even though the PDF said those folders were empty. They have been separated into `evidence/` and `verification/` and mounted once in `main.py`. The old unsafe endpoints are replaced; new upload lifecycle is awaiting_upload → received → ready (or rejected); upload link TTL 15 min, read link TTL 5 min. Owner-only minting; read links are bearer capabilities. No storage key is exposed. Local storage is private; MinIO adapter is optional and uses the signed API proxy (not direct S3 presigned URLs).
- Verification uses server-derived ownership, target/document validation, open-request unique key, state history, reviewer checks, resubmit, and record updates for performance, achievements and documents. Identity/sport-profile approval is recorded but M1 ProfileCacheService must still apply it. Cross-collection transactions/outbox and notification jobs are not implemented; concurrent review/edit and migration of legacy request rows require integration review. Existing storage rows from the previous adapter are not migrated; test on fresh data.
- Added Flutter actions for all requested screens using shared theme: P11, P13, P18–P20, P22–P23, V01–V05 as flows, not separately named routes for every ID. Performance/achievement create/edit/delete included. Manual metric form uses sport ID/key (M1/M2 config renderer integration remains). File size/type validation and preview included. Signed URLs expire after five minutes; reopen detail for a fresh link.
- Metric validation checks configured units/ranges and finite values on create/edit. Direction supports lower/min and default higher. Sports without definitions use legacy permissive behavior; M1 must supply authoritative metric configs. Verified records protected. Public stats deliberately owner-only until M4 authorization/projection is integrated. Non-owner certificate access, media moderation, transcoding and thumbnail background jobs, purge/audit integration and cross-module event/endorsement contracts remain to be validated/finished with the team.
- Actual checks in authoring environment: 10 pure Python policy/schema tests passed; 1 API integration wrapper skipped because mongomock was unavailable and external installation failed. Python compileall passed for M5 modules. Flutter, Docker, MongoDB/MinIO/ClamAV integration and full API tests could not be executed here. Widget and API tests are included for your machine. Flutter formatting/analyze/compile remain to be run; do not format the whole repo. No production secrets created. Existing client Firebase public config is from the uploaded project.
