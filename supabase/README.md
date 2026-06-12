# Obli Supabase Setup

This folder contains the Supabase schema for Obli backend-owned user details,
organization access, Procore connection metadata, and sync/audit bookkeeping.

## Apply Locally Or In Supabase

From a Supabase-linked project:

```sh
supabase db push
```

Or paste the SQL from `migrations/202606120001_obli_user_backend.sql` into the
Supabase SQL editor.

## Backend Contract

The iOS app should not talk to Supabase directly for Procore secrets. The Obli
backend should use Supabase with the service role key, then expose the app's
existing API contract:

- `POST /api/procore/oauth/start`
- `POST /api/procore/oauth/complete`
- `GET /api/auth/session`
- `POST /api/auth/refresh`
- `POST /api/auth/signout`
- `GET /api/procore/projects`
- `GET /api/procore/directory`
- `POST /api/procore/rfis`
- `POST /api/procore/rfis/:id/attachments`
- `GET /api/procore/rfis/:id/status`
- `PATCH /api/procore/rfis/:id`

Do not store plaintext Procore access or refresh tokens. Store only encrypted
token payloads or move secret material to Supabase Vault/another managed secret
store and keep the secret reference in `procore_connections`.
