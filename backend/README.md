# Obli API Backend

The primary local backend is now a Python FastAPI app. It owns server-side
OpenAI and Procore credentials and exposes the routes the Swift app calls.

The older dependency-free Node scaffold remains available as `npm run api:node`
while the FastAPI backend is built out.

## Run

Create a real local environment file first:

```sh
cp .env.example .env
```

Fill `.env` with server-side values. OpenAI and Procore secrets belong in this
backend `.env`, not in the iOS app.

```sh
npm run api
```

Then check:

```sh
curl -sS http://127.0.0.1:8787/health
```

Run the FastAPI smoke check:

```sh
npm run api:check
```

To run a real transcription smoke with an audio file:

```sh
npm run api:check -- /absolute/path/to/voice-note.m4a
```

## Modes

Default:

```sh
PROCORE_ENABLED=false
```

`PROCORE_ENABLED=false` keeps Procore writes disabled while real OpenAI
transcription can still run.

iOS tests also force app-side test mode through `XCTestConfigurationFilePath`;
you can force the same behavior in a local run with:

```sh
OBLI_TEST_MODE=1
```

In test mode, the app uses fake auth/Procore services and does not launch
Procore OAuth, complete real OAuth callbacks, or depend on Keychain sessions.

Live Procore/Supabase mode is intentionally not fully implemented in FastAPI
yet. The next backend slice should add:

- Supabase profile/session persistence from `supabase/migrations`
- Procore OAuth exchange and token refresh
- Procore company/project/directory discovery
- Procore RFI/attachment/status/note API calls
- OpenAI RFI extraction and Procore context lookup

Do not put OpenAI or Procore secrets in the iOS app. Keep them in the backend
environment only.

See `docs/local-live-backend-setup.md` for the exact `.env` keys and the Xcode
scheme environment variables needed to make the simulator call this backend.
