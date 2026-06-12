# Local Live Backend Setup

Use this when you want the simulator to call the backend for real transcription
while keeping Procore login disabled, then later enable Procore sandbox work.

## 1. Fill In Backend Secrets

Create a repo-root `.env` from `.env.example`:

```sh
cp .env.example .env
```

Fill values in `.env`. Keep this file uncommitted.

For real OpenAI transcription/extraction:

```sh
OPENAI_API_KEY=sk-...
TRANSCRIPTION_MODEL=gpt-4o-transcribe
RFI_EXTRACTION_MODEL=gpt-5.4-mini
TITLE_MODEL=gpt-5.4-mini
```

For Procore sandbox:

```sh
PROCORE_ENABLED=true
PROCORE_CLIENT_ID=your_sandbox_client_id
PROCORE_CLIENT_SECRET=your_sandbox_client_secret
PROCORE_REDIRECT_URI=obli://auth/procore/callback
PROCORE_BASE_URL=https://sandbox.procore.com
PROCORE_OAUTH_BASE_URL=https://login-sandbox.procore.com
PROCORE_AUTHORIZATION_URL=https://login-sandbox.procore.com/oauth/authorize
PROCORE_TOKEN_URL=https://login-sandbox.procore.com/oauth/token
PROCORE_API_BASE_URL=https://sandbox.procore.com
PROCORE_ACCESS_TOKEN=your_current_sandbox_access_token
PROCORE_REFRESH_TOKEN=your_current_sandbox_refresh_token
PROCORE_COMPANY_ID=your_company_id
PROCORE_PROJECT_ID=your_project_id
PROCORE_RFI_MANAGER_ID=your_directory_user_id
```

`PROCORE_RFI_MANAGER_ID` is the Procore directory user ID for the person who can
manage RFIs in the sandbox project. If you do not know it yet, start with
`PROCORE_ENABLED=false`, run the mock app, or fetch directory once you have a
valid token and project ID.

## 2. Start The Backend

Install Python dependencies once:

```sh
python3 -m pip install -r backend/requirements.txt
```

```sh
npm run api
```

Check:

```sh
curl -sS http://127.0.0.1:8787/health
```

The response should show:

```json
{
  "openAIConfigured": true,
  "procoreConfigured": false,
  "supabaseConfigured": true
}
```

## 3. Tell The iOS App To Use The Backend For Transcription

In Xcode:

1. Open **Product > Scheme > Edit Scheme...**
2. Select **Run > Arguments**
3. Confirm the shared scheme has these environment variables enabled:
   - `OBLI_BACKEND_ENABLED` = `1`
   - `OBLI_PROCORE_ENABLED` = `0`
   - `OBLI_API_BASE_URL` = `http://127.0.0.1:8787`

Leave `OBLI_PROCORE_ENABLED` unset or set to `0` for this transcription-first
test. The app will use the real backend for transcription/extraction/context
but keep fake auth and fake Procore project data, so the Procore login screen
does not appear.

For later Procore sandbox validation, add:

```text
OBLI_PROCORE_ENABLED=1
```

Only do that after OAuth, token refresh, project discovery, and directory
discovery are implemented in FastAPI.

## 4. Current Backend Behavior

Implemented:

- `.env` loading
- OpenAI transcription when `OPENAI_API_KEY` is present
- FastAPI health check with OpenAI/Procore/Supabase readiness flags
- Optional real transcription smoke with `npm run api:check -- /path/to/audio.m4a`
- Legacy Node scaffold remains available through `npm run api:node`

Still rough/next:

- OpenAI RFI extraction in FastAPI
- OpenAI/Procore context summary in FastAPI
- Procore company/project/directory discovery in FastAPI
- Full Procore OAuth token exchange and refresh persistence
- Supabase-backed session/profile persistence
- Final verification of exact Procore RFI/attachment endpoint payloads against
  your sandbox account
- Procore note logging live endpoint mapping
