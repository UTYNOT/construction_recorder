# Supabase User Backend Plan

## Purpose

Use Supabase as Obli's backend data store for user details, organization access,
project membership, Procore connection metadata, and idempotent sync records.
The iOS app remains local-first with SwiftData and calls the Obli backend API.
It should not call Supabase directly for Procore tokens or OpenAI work.

## Files Created

- `supabase/README.md`
- `supabase/migrations/202606120001_obli_user_backend.sql`

## Ownership Split

The iOS app owns:

- local drafts, audio paths, attachments, transcript edits, and sync queue state
- short-lived app session token in Keychain
- current display state from `UserAccount`, `Project`, `RFI`, and `SyncJob`

The Obli backend owns:

- Supabase service role access
- Procore OAuth state and callback handling
- encrypted Procore token storage
- OpenAI calls
- Procore projects, directory lookup, RFI submit, attachment upload, status fetch,
  and note logging
- idempotency records for Procore RFI creation and attachment upload

Supabase owns:

- `user_profiles`: display name, email, Procore metadata, connection state
- `obli_organizations` and `organization_members`: company/workspace access
- `procore_connections`: encrypted token payload references and refresh metadata
- `obli_sessions`: hashed app session tokens for the iOS backend contract
- `procore_projects`, `project_members`, `procore_directory_people`,
  `project_defaults`: project access and Procore-derived defaults
- `rfi_submission_records`, `rfi_attachment_records`: backend idempotency/audit
- `audit_events`: operational trail

## iOS Contract To Preserve

The current Swift client expects these auth responses to decode flexibly:

```json
{
  "sessionToken": "opaque-backend-session-token",
  "expiresAt": "2026-06-12T18:00:00Z",
  "isProcoreConnected": true,
  "user": {
    "displayName": "Sam Carter",
    "email": "sam.carter@example.com",
    "procoreUserID": "12345",
    "procoreCompanyID": "117"
  }
}
```

Keep these backend endpoints:

- `POST /api/procore/oauth/start`
- `POST /api/procore/oauth/complete`
- `GET /api/auth/session`
- `POST /api/auth/refresh`
- `POST /api/auth/signout`

The backend should hash `sessionToken` before storing it in `obli_sessions`.
Only the unhashed token goes to the iOS app and Keychain.

## Recommended Backend Flow

1. `POST /api/procore/oauth/start`
   - Generate OAuth `state`.
   - Store `state_hash`, optional user id, redirect URI, encrypted PKCE verifier,
     and expiry in `procore_oauth_states`.
   - Return Procore authorization URL to iOS.

2. `POST /api/procore/oauth/complete`
   - Validate callback URL and state.
   - Exchange code with Procore.
   - Upsert `user_profiles`.
   - Upsert `procore_connections` with encrypted token payload or a secret ref.
   - Upsert default `obli_organizations` and `organization_members`.
   - Create an opaque app session, store its hash in `obli_sessions`.
   - Return the auth response shape above.

3. `GET /api/auth/session`
   - Read bearer token.
   - Hash and find a live `obli_sessions` row.
   - Return profile plus connection state.

4. `POST /api/auth/refresh`
   - If the Obli app session is near expiry, rotate it.
   - If Procore token is near expiry, refresh through Procore and update
     `procore_connections`.
   - Return a new `sessionToken` only when rotated.

5. `POST /api/auth/signout`
   - Revoke the current `obli_sessions` row.
   - Do not revoke Procore globally unless the user explicitly disconnects.

## Project And Directory Sync

When `/api/procore/projects` is called:

1. Validate the app session.
2. Load the caller's active `procore_connections`.
3. Refresh Procore token if needed.
4. Fetch Procore projects.
5. Upsert `procore_projects` and `project_members`.
6. Return:

```json
{
  "projects": [
    {
      "id": "2184",
      "companyID": "117",
      "name": "Mercer Tower",
      "code": "MER-L2"
    }
  ]
}
```

When `/api/procore/directory?company_id=117&project_id=2184` is called:

1. Validate project access.
2. Fetch/refresh Procore directory people.
3. Upsert `procore_directory_people`.
4. Return:

```json
{
  "people": [
    { "id": "D-1", "name": "Nora Kim", "role": "RFI manager" },
    { "id": "D-2", "name": "Elena Voss", "role": "Structural engineer" }
  ]
}
```

The iOS app now preserves `rfiManagerProcoreID` and `assigneeProcoreIDs` when
directory defaults are used.

## RFI Submit And Idempotency

For `POST /api/procore/rfis`, require:

- `Idempotency-Key` header
- `localID`
- `companyID`
- `projectID`
- `subject`
- `question`
- `dueDate`
- `rfiManager` and, when available, `rfiManagerProcoreID`
- `assignees` and, when available, `assigneeProcoreIDs`

Backend steps:

1. Check `rfi_submission_records.idempotency_key`.
2. If already created, return the stored Procore ID/number.
3. Validate project access and Procore token.
4. Map person IDs to Procore API fields.
5. Create the RFI in Procore.
6. Store request/response payloads with sensitive text minimized.
7. Return:

```json
{
  "rfi": {
    "id": "928812",
    "number": "RFI-777"
  }
}
```

## Security Rules

- Never store plaintext Procore tokens in Supabase.
- Prefer Supabase Vault or backend-managed envelope encryption for token payloads.
- Store only token ciphertext or a `token_secret_ref` in `procore_connections`.
- Backend service role may insert/update operational tables.
- RLS allows authenticated users to read only their profile, organization/project
  membership, project directory/defaults, and their own submission metadata.
- Redact transcripts, raw RFI text, audio paths, tokens, and callback URLs from logs.

## Environment Variables For Backend

```sh
SUPABASE_URL=
SUPABASE_SERVICE_ROLE_KEY=
SUPABASE_JWT_SECRET=
OBLI_SESSION_SECRET=
PROCORE_CLIENT_ID=
PROCORE_CLIENT_SECRET=
PROCORE_REDIRECT_URI=
PROCORE_ENABLED=false
OPENAI_API_KEY=
```

Keep these server-side only. Do not add them to the iOS app bundle.

## Implementation Status (datastore-first phase — done 2026-06-14)

Wired in the backend, **gated** on `settings.supabase_enabled` (service-role key) +
`OBLI_TOKEN_ENC_KEY`; falls back to `.env` when off so dev/tests are unchanged.

- ✅ `supabase_store.py` (PostgREST + auth-admin over httpx, service role), `crypto.py`
  (Fernet), `token_store.py` (env|supabase ProcoreTokenStore).
- ✅ Procore tokens → **encrypted** `procore_connections` (owner `auth.users`/`user_profiles`
  get-or-created on connect); `get_valid_settings`/exchange/refresh go through the store.
- ✅ RFI create idempotency via `rfi_submission_records.idempotency_key`; `rfi_attachment_records`;
  `audit_events` on connect/refresh/rfi.created/attachment.uploaded; `procore_projects` cache.
- ✅ `/health` reports `supabaseDatastore`; live write/read verified with the service-role key.

**Remaining / deferred** (pairs with in-app OAuth): Supabase Auth UI, `obli_sessions`
multi-device sessions, org/member RLS enforcement, directory/`project_defaults` caching.
The existing `.env` token keeps working until the next Procore connect migrates it into
`procore_connections`.
