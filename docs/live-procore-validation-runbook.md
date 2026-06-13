# Live Procore Sandbox Validation Runbook

This repo contains the iOS app, tests, design system, backend contracts, a
FastAPI backend at `backend/obli_api`, and a legacy local mock scaffold at
`backend/server.mjs`. With `PORT=8787`, FastAPI runs at
`http://127.0.0.1:8787`.

> **STATUS (2026-06-12): The Procore OAuth + REST integration is now implemented
> and live-validated against the sandbox** (projects, directory, RFI create,
> status, note). The "Current Blockers" below are largely resolved. For the exact
> working endpoints, the Procore API quirks discovered, the remaining gaps
> (attachment upload, in-app login), and the diagnostic process, read
> [`procore-integration-findings.md`](procore-integration-findings.md) first.

## Current Blockers (mostly resolved — see findings doc)

- ~~FastAPI implements transcription-first routes, not the full Procore
  implementation.~~ Procore OAuth + data routes are now implemented in
  `backend/obli_api/main.py` + `procore_client.py`.
- `backend/server.mjs` is a legacy mock/live-contract reference, not the primary
  backend.
- The iOS app expects `/api/procore/*`, `/api/auth/*`, `/api/rfi/extract`, and
  `/api/transcriptions` — all now present.
- Remaining: attachment upload (404, needs prostore flow) and reconciling the
  in-app `obli://` login with the backend-hosted OAuth redirect.
- Procore OAuth and refresh tokens must remain server-side (they are persisted to
  the gitignored `.env`).

## Backend Readiness Checklist

Before running the simulator flow, confirm:

- Supabase migration has been applied.
- Backend has `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`,
  `OBLI_SESSION_SECRET`, `PROCORE_CLIENT_ID`, `PROCORE_CLIENT_SECRET`,
  `PROCORE_REDIRECT_URI`, and `OPENAI_API_KEY` configured.
- `PROCORE_ENABLED=true` only after OAuth callback and token refresh are working.
- Backend listens at `http://127.0.0.1:8787` for local simulator validation.
- `GET /health` returns HTTP `2xx`.

## Test Mode

During XCTest runs, and when `OBLI_TEST_MODE=1` or `-OBLITestMode` is present,
the iOS app disables real Procore login paths. It uses fake auth, fake Procore
project/directory/RFI services, and an in-memory SwiftData store. This keeps
unit/UI tests from opening OAuth, completing real callbacks, or relying on
Keychain state.

For regular simulator Run, real backend transcription is off unless the Xcode
scheme has:

- `OBLI_BACKEND_ENABLED=1`
- `OBLI_API_BASE_URL=http://127.0.0.1:8787`

Leave `OBLI_PROCORE_ENABLED` unset or `0` during transcription testing. Add
`OBLI_PROCORE_ENABLED=1` only when intentionally testing Procore login and
sandbox sync. Backend secrets go in repo-root `.env`; iOS only gets the base URL
and enable flags.

## Smoke Checks

Run these from the repo root:

```sh
npm run api
```

In another terminal:

```sh
curl -sS http://127.0.0.1:8787/health
```

Run the full local contract smoke check:

```sh
npm run api:check
```

Run a real transcription smoke with an audio file:

```sh
npm run api:check -- /absolute/path/to/voice-note.m4a
```

Run the legacy Node contract scaffold separately:

```sh
npm run api:node
npm run api:check:node
```

## Procore Discovery Targets

FastAPI should discover sandbox IDs after OAuth succeeds instead of requiring
manual entry for every ID:

1. `GET /api/procore/companies` fetches sandbox companies and stores the chosen
   company in Supabase.
2. `GET /api/procore/projects?company_id=...` returns `{ projects: [...] }` and
   upserts `procore_projects`.
3. `GET /api/procore/directory?company_id=...&project_id=...` returns
   `{ people: [...] }`, upserts `procore_directory_people`, and stores the
   default RFI manager in `project_defaults`.
4. `POST /api/procore/context` must be added because Swift already calls it
   during RFI review.

Start OAuth:

```sh
curl -sS -X POST http://127.0.0.1:8787/api/procore/oauth/start \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json' \
  -d '{}'
```

Expected: JSON with `authorizationURL`.

## OAuth Callback And Token Refresh

1. Open the app in the simulator.
2. Tap Connect Procore.
3. Complete Procore auth in the browser.
4. Confirm the callback returns to the app through the `obli` URL scheme.
5. Confirm the backend receives `POST /api/procore/oauth/complete`.
6. Confirm Supabase rows:
   - `user_profiles`
   - `procore_connections`
   - `obli_sessions`
   - `audit_events`
7. Relaunch the app and confirm `GET /api/auth/session` restores the session.
8. Force a near-expired session/token and confirm `POST /api/auth/refresh`
   returns a valid session.

## Project And Directory Validation

After sign-in:

1. Confirm `GET /api/procore/projects` returns sandbox projects.
2. Confirm project picker shows company/project IDs.
3. Select a project.
4. Continue a voice note to RFI review.
5. Confirm `GET /api/procore/directory?company_id=...&project_id=...` runs.
6. Confirm RFI manager and assignees can be defaulted from Procore directory.
7. Confirm default person IDs are preserved until the reviewer edits the names.

## Sandbox RFI Creation

1. Capture or seed a draft with:
   - subject
   - question
   - due date
   - RFI manager
   - assignees
   - company/project IDs
2. Preview the RFI.
3. Tap Send to Procore.
4. Confirm backend receives `POST /api/procore/rfis` with:
   - `Idempotency-Key`
   - `localID`
   - `companyID`
   - `projectID`
   - `rfiManagerProcoreID` when available
   - `assigneeProcoreIDs` when available
5. Confirm Procore returns ID/number.
6. Confirm app status becomes awaiting response and RFI detail shows Procore
   number/ID.
7. Retry the same queued job and confirm no duplicate RFI is created.

## Attachment Upload

1. Attach a photo before submit.
2. Submit the RFI.
3. Confirm backend receives
   `POST /api/procore/rfis/{id}/attachments?company_id=...&project_id=...`.
4. Confirm file field name is `attachment`.
5. Confirm `rfi_attachment_records` stores the upload by idempotency key.
6. Confirm app attachment state becomes uploaded.
7. Simulate upload failure and confirm the RFI remains submitted while the
   attachment can retry.

## Status Fetch

1. Open a submitted RFI detail.
2. Queue or trigger status fetch.
3. Confirm backend receives
   `GET /api/procore/rfis/{id}/status?company_id=...&project_id=...`.
4. Confirm statuses map to app states:
   - Procore open/submitted -> awaiting response
   - answered/responded -> responded
   - closed -> closed
5. Confirm ball-in-court, response text, author, and responded timestamp appear
   when present.

## Note Logging

1. Create an RFI draft with AI context.
2. Choose log note instead or log a note from detail.
3. Confirm backend receives
   `PATCH /api/procore/rfis/{id}?company_id=...&project_id=...`.
4. Confirm body includes `note`, `loggedNote`, and `updateType: field_note`.
5. Confirm idempotent retry does not duplicate notes when the backend can
   de-duplicate by `Idempotency-Key`.

## iOS Verification Commands

After backend smoke checks pass, run:

```sh
xcodebuild test -project Construction_Recorder.xcodeproj -scheme Construction_Recorder -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5' -quiet
```

```sh
xcodebuild -project Construction_Recorder.xcodeproj -scheme Construction_Recorder -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build -quiet
```

## Done Criteria

The remaining goal gap is closed only when a user can:

- complete Procore OAuth callback
- restore and refresh an Obli session
- fetch real Procore projects
- fetch real Procore directory people
- create exactly one sandbox RFI
- upload an attachment to that RFI
- fetch status from Procore
- log an RFI note
- see the status trail in the app afterward
