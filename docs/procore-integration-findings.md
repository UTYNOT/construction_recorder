# Procore Integration — Findings, Errors, and Process

> Written 2026-06-12 after wiring and live-validating the FastAPI Procore
> integration against the real sandbox. Read this before touching
> `backend/obli_api/procore_client.py` or the `/api/procore/*` routes. It records
> the exact Procore API errors hit, the fixes, and the diagnostic process so the
> next agent doesn't rediscover them.

## TL;DR status

The **backend ↔ Procore sandbox** path is real and validated. The **iOS app ↔ backend Procore login** is not yet reconciled.

| Capability | Endpoint | Status |
| --- | --- | --- |
| OAuth connect + token persistence | `GET /auth/procore/connect` → `/auth/procore/callback` | ✅ validated |
| List projects | `GET /api/procore/projects` | ✅ validated (live data) |
| Project directory | `GET /api/procore/directory` | ✅ validated (roles come back empty) |
| Create RFI | `POST /api/procore/rfis` | ✅ validated (created RFIs 100711, 100712) |
| RFI status | `GET /api/procore/rfis/{id}/status` | ✅ validated |
| Log note | `PATCH /api/procore/rfis/{id}` (→ Procore reply) | ✅ validated |
| View response attachment | `GET /api/procore/rfis/{id}/attachments/{aid}` (proxy) | ✅ validated (RFI #6: PDF + PNG) |
| Attachment upload | File Uploads → S3 → `PATCH rfi.question.attachments` | ⚠️ attaches but stores a non-viewable pointer in sandbox — see below |
| Edit question text | `PATCH rfi.question.body` (in `update_rfi`) | ✅ validated — syncs + preserves attachments (RFI 100711) |
| In-app Procore login | app `Connect Procore` flow | ❌ NOT wired (redirect mismatch) |

Sandbox used: company **4284741** ("Obli"), project **330532** ("Sandbox Test
Project"). Two test RFIs (100711, 100712) remain in the sandbox.

## How the OAuth flow actually works here

`PROCORE_REDIRECT_URI` is registered as `http://localhost:8787/auth/procore/callback`
— i.e. it points at **the backend**, not the app's `obli://` scheme. So:

1. Start the backend: `npm run api` (uvicorn on `:8787`).
2. Open **`http://localhost:8787/auth/procore/connect`** in a browser.
3. Log into the Procore **sandbox** (`login-sandbox.procore.com`) and authorize.
4. Procore redirects to the backend callback; the backend exchanges the code and
   **writes the tokens back into the gitignored `.env`** (`PROCORE_ACCESS_TOKEN`,
   `PROCORE_REFRESH_TOKEN`, `PROCORE_EXPIRES_IN`, `PROCORE_TOKEN_ACQUIRED_AT`,
   and `PROCORE_COMPANY_ID` if it was empty) via `config.persist_env_values`.
5. The success page lists companies/projects with their IDs.
6. `GET /health` now shows `"procoreConnected": true`.

Token refresh is automatic: `procore_client.get_valid_settings()` refreshes when
the access token is within 120s of expiry and re-persists to `.env`.

## Procore RFI create — the errors, in the order they appeared

Each was found by reading the **raw Procore 400 body** (see Process below). The
fixes are baked into `procore_client.create_rfi`.

1. **`{"errors":{"rfi_manager_id":"invalid"}}`**
   - Cause: `rfi_manager_id` is required and must be a user with RFI-manager
     permission. General project-directory users (`/projects/{id}/users`) do NOT
     qualify.
   - Fix: source managers from **`GET /rest/v1.0/projects/{id}/rfis/potential_rfi_managers`**
     (note: `/projects/{id}/potential_rfi_managers` is a 404 — it must be nested
     under `/rfis`). The client auto-resolves the first eligible manager when the
     app doesn't pin one.

2. **`"param is missing or the value is empty or invalid: question"`**
   - Cause: the create payload used a `questions: [{body}]` array. Procore create
     wants a **singular `question` object**.
   - Fix: send `rfi: { question: { body: "..." } }`. (A `questions` array → 400.)

3. **`{"errors":{"assignees":["required"]}}`**
   - Cause: this project's RFI configuration requires ≥1 assignee.
   - Fix: when the app sends no `assignee_ids`, fall back to `[rfi_manager_id]`.
     (Assignee requirements vary by company RFI config — other projects may not
     require this.)

Working create payload shape:

```json
{
  "project_id": 330532,
  "rfi": {
    "subject": "…",
    "question": { "body": "…" },
    "rfi_manager_id": 99519,
    "assignee_ids": [100299]
  }
}
```

Headers: `Authorization: Bearer <token>` and **`Procore-Company-Id: <company_id>`**
(required on company/project-scoped calls), plus `company_id` as a query param.

## Note logging — endpoint correction

The app calls `PATCH /api/procore/rfis/{id}`. There is **no RFI `/comments`
endpoint** (404). A logged field note is a **reply**:
`POST /rest/v1.0/projects/{id}/rfis/{rfi_id}/replies` with body
`{"reply": {"body": "…"}}` → 201. The backend route maps the PATCH to this.

## Attachment upload — solved (File Uploads flow)

`POST /rest/v1.0/projects/{id}/rfis/{rfi_id}/attachments` **404s**; top-level
`rfi.attachments` is ignored; reply attachment fields are silently dropped.
The flow that actually works (`procore_client.upload_rfi_attachment`, validated
2026-06-13):

1. `POST /rest/v1.1/companies/{cid}/uploads` with `{response_filename, response_content_type}`
   → `{uuid, url, fields}` (a signed S3 POST form).
2. `POST` the file to that `url` with the returned `fields` + the file part (no auth,
   file last) → **204**.
3. `PATCH /rest/v1.0/projects/{pid}/rfis/{id}` with
   `{rfi:{question:{body:<current question body>, attachments:[uuid]}}}`.
   - The question **body is required** or Procore 400s `question: {body: ["can't be blank"]}`.
   - `attachments:[uuid]` **appends** (so the app's one-upload-job-per-photo model is fine);
     `prostore_files`/`upload_uuids` did **not** attach.
   - Evidence lands on the RFI **Request** (the question), matching the web UI's
     "Request → Attachments" field.

### RFI field write support (probed live 2026-06-14, RFI #9 / sandbox)
On `create_rfi`/`update_rfi`, of the fields we tried:
- ✅ **`private`** (bool) and **`reference`** (string) take and read back.
- ❌ **`prefix`** is **ignored** — Procore controls RFI numbering at the project level; you can't set a per-RFI prefix via the API. → The app applies the prefix **for display only** (`RFI.displayNumber` = project `rfiNumberPrefix` + zero-padded number, e.g. "RFI-009").
- ❌ **`cost_code`** and **`project_stage`** as **strings** are ignored — these are **ID references** (need `cost_code_id` / a project-stage id from per-project lists). Surfaced as **app-local** fields for now; true Procore sync needs ID pickers (deferred).
- Full RFI field list (for future parity work): `received_from`, `distribution_list`, `priority`, `project_stage`, `cost_code`, `reference`, `private`, `drawing_number`, `specification_section`, `prefix`, `full_number`, `custom_fields`, `custom_textfield_1/2`.

### ⚠️ Open: no RFI attachment delete endpoint
`DELETE /rest/v1.0/projects/{pid}/rfis/{id}/attachments/{aid}` (and `…/rfi_attachments/{aid}`) both **404**. The write API only **appends** question attachments (`attachments:[uuid]`), with no documented "set/remove". So **delete-on-Procore isn't feasible** via the API found — the app deletes the local copy only (and it's moot until the upload-bytes issue below is fixed). Needs Procore research if attachment removal is required.

### ⚠️ Open: API-uploaded attachments aren't viewable (prostore pointer)

The attachment **appears** on the RFI, but its bytes don't render. Diagnosed
2026-06-14 (RFI #8 / sandbox):
- Uploading a **5-byte** file "HELLO" → the attachment downloads as a **26-byte
  ULID** (e.g. `01KV0C8X…`), not "HELLO". So it's not truncation — `attachments:[uuid]`
  produces a **prostore *pointer*** attachment, not the file.
- API-uploaded attachments come back `can_be_viewed: false`; **web-UI-uploaded files
  on the same sandbox download fine** (RFI #6: 185 KB PNG + 351 KB PDF, `can_be_viewed: true`).
  So the sandbox can store/serve files — our API path just isn't finalizing them.
- The download `url` is a FAS v5 endpoint that 302s to a presigned S3 object; that
  object holds the 26-byte pointer. (httpx doesn't forward the bearer cross-host on
  redirect, so the proxy's S3 fetch is unauthenticated — correct.)
- **Likely cause:** Procore's web upload runs a finalization step (prostore file
  record → attach) that bare `attachments:[upload_uuid]` doesn't trigger; structured
  forms (`{upload_uuid}`/`{uuid}`/`{upload_id}`) were rejected/ignored.
- **Next:** research Procore's exact "attach an uploaded file to an RFI question"
  finalization, or verify in **production** (sandbox may not run the file processor
  for API uploads). The app now shows "may still be processing on Procore" instead of
  a hard error, and the chip shows a friendly name instead of the storage key.
- My earlier "validated" note was premature — I'd only confirmed the attachment
  *appeared*, not that its bytes were retrievable.

## Response attachments — viewing them (validated live)

Reading attachments the **office sends back** works (distinct from upload, still open).
On a full RFI fetch (`GET /rest/v1.0/projects/{pid}/rfis/{id}`), each `questions[]`
and `questions[].answers[]` may carry an `attachments` array:

```jsonc
{ "id": 12057599, "filename": "Screenshot ….png", "name": "…", "viewable": true,
  "url": "https://sandbox.procore.com/fas/api/v5/files/…?companyId=…&projectId=…&sig=…" }
```

- The `url` is signed **but still requires the bearer token** — a no-auth GET returns
  401; with `Authorization: Bearer <token>` it returns 200 + the bytes. So the token
  must stay server-side.
- `_map_status` now emits each thread entry's `attachments` as `{id, filename, contentType}`
  (no URL). The app downloads via the proxy `GET /api/procore/rfis/{id}/attachments/{aid}`,
  which re-fetches the RFI, finds the attachment by id (no arbitrary-URL proxy → no SSRF),
  GETs the signed url with the token, and streams it back.
- **Gotcha:** filenames can contain Unicode (e.g. U+202F narrow no-break space). HTTP
  headers are latin-1, so `Content-Disposition` uses an ASCII `filename=` + RFC 5987
  `filename*=UTF-8''…` (see `_content_disposition`). A raw f-string 500s.
- Validated on sandbox RFI #6 (id 100753, project 330532, company 4284741): a PDF
  (id 10816979) and a PNG (id 12057599) both download and open in QuickLook.

## App-side login gap

Because the OAuth redirect lands on the backend (not `obli://`), the iOS app's
in-app `Connect Procore` flow (`/api/procore/oauth/start` → expects an `obli://`
callback → `/api/procore/oauth/complete`) won't complete as wired. The backend's
data endpoints work regardless using the server-side token. Reconciling the app
login (e.g. app opens the backend connect URL, then calls `/api/auth/session`) is
the next app-side task. Note the app scheme still has `OBLI_PROCORE_ENABLED=0`.

## Diagnostic process (reuse this)

1. **Don't trust the wrapped error.** The FastAPI route collapses failures to
   `procore_request_failed`. To see the real cause, call Procore **directly** with
   the stored token and print `response.text`:
   ```sh
   python3 -c "
   import asyncio, httpx
   from backend.obli_api.config import get_settings
   s = get_settings()
   H = {'Authorization': f'Bearer {s.procore_access_token}', 'Procore-Company-Id': '4284741', 'Accept': 'application/json'}
   async def main():
       async with httpx.AsyncClient(timeout=30) as c:
           r = await c.post('https://sandbox.procore.com/rest/v1.0/projects/330532/rfis', headers=H, params={'company_id':'4284741'}, json={...})
           print(r.status_code, r.text[:2000])
   asyncio.run(main())"
   ```
   (`procore_client._error_text` now also surfaces the `errors` field, so route
   errors are less opaque than they were.)
2. **Fix one validation error at a time** — Procore returns them one per response,
   so iterate: manager → question shape → assignees.
3. **Probe unknown sub-resources with GET** before POSTing (e.g. `GET …/replies`
   returned `200 []`, confirming the path and revealing the resource name).
4. **Restart the server** after editing backend code — `run_api.py`/uvicorn runs
   without `--reload`:
   ```sh
   lsof -ti tcp:8787 | xargs kill -9; nohup python3 backend/run_api.py >/tmp/obli-api.log 2>&1 &
   ```
5. **Re-validate through the backend endpoint**, not just the direct call, so the
   route mapping (request model → Procore → contract response shape) is exercised.

## Switching sandbox → production Procore

The Procore environment is a single config switch — the iOS app needs **no change**
(it only talks to the backend; the backend owns the Procore URLs/tokens):

1. Register a **production** Procore app (production developer portal) → get prod
   `PROCORE_CLIENT_ID` / `PROCORE_CLIENT_SECRET`.
2. In the backend `.env`: set `PROCORE_ENV=production` and the prod credentials.
   `config.procore_env_defaults()` derives `api.procore.com` / `login.procore.com`
   automatically (explicit `PROCORE_API_BASE_URL` / `PROCORE_OAUTH_BASE_URL`
   override if ever needed).
3. Clear any stale sandbox tokens (`PROCORE_ACCESS_TOKEN`/`REFRESH_TOKEN`) and
   re-run the connect flow (`/auth/procore/connect`).
4. `GET /health` shows `"procoreEnv":"production"`. The same projects/directory/
   RFI flow then runs against the real company.

⚠️ In production, RFI creation writes **real** records — do not run the test-RFI
validations there.

## Security note

Real secrets (OpenAI key, Procore client secret, Supabase keys) live only in the
gitignored repo-root `.env`. During this session the OpenAI key was pasted into a
chat transcript and should be rotated. Never commit `.env`; never echo secrets.
