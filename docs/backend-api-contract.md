# Obli Backend API Contract

The iOS app is configured to call the Obli backend at `http://127.0.0.1:8791`
for local development. The backend is not currently implemented in this repo,
but the Swift client and tests already define the contract below.

## Global Rules

- Use HTTPS outside local development.
- Accept `Authorization: Bearer <obli-session-token>` on authenticated routes.
- JSON requests use `Content-Type: application/json` and `Accept: application/json`.
- Multipart uploads use `multipart/form-data`.
- Return HTTP `2xx` for success.
- Return typed JSON errors for failures where possible.
- Honor `Idempotency-Key` on RFI creation, attachment upload, and note logging.
- Do not expose Procore or OpenAI secrets to iOS.

## Auth Endpoints

### `POST /api/procore/oauth/start`

Starts Procore OAuth.

Response:

```json
{
  "authorizationURL": "https://login.procore.com/oauth/authorize?...",
  "state": "opaque-state"
}
```

Accepted aliases include `authorizationUrl`, `authorization_url`, or `url`,
optionally wrapped in `data`.

### `POST /api/procore/oauth/complete`

Completes OAuth using the URL received by the iOS custom URL scheme.

Request:

```json
{
  "callbackURL": "obli://auth/procore/callback?code=...&state=..."
}
```

Response:

```json
{
  "sessionToken": "opaque-obli-session-token",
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

The backend stores only a hash of `sessionToken`.

### `GET /api/auth/session`

Headers:

- `Authorization: Bearer <obli-session-token>`

Returns the same session/profile shape as OAuth complete. Use HTTP `401` or
`403` when the token is missing, expired, or revoked.

### `POST /api/auth/refresh`

Headers:

- `Authorization: Bearer <obli-session-token>`

Refreshes/rotates the Obli app session and refreshes Procore tokens server-side
when needed. Return the same session/profile shape. Include `sessionToken` when
the app token is rotated.

### `POST /api/auth/signout`

Headers:

- `Authorization: Bearer <obli-session-token>`

Revokes the current Obli app session. Any HTTP `2xx` is accepted.

## Procore Project Endpoints

### `GET /api/procore/projects`

Headers:

- `Authorization: Bearer <obli-session-token>`

Response:

```json
{
  "projects": [
    {
      "id": "P-2184",
      "companyID": "C-117",
      "name": "Mercer Tower",
      "code": "MER-L2"
    }
  ]
}
```

Accepted shapes include a direct array, `projects`, `data.projects`, or
`data.items`. Accepted project ID aliases include `projectID`, `projectId`, and
`procoreProjectID`. Accepted company aliases include `companyId` and
`procoreCompanyID`.

### `GET /api/procore/directory?company_id=...&project_id=...`

Headers:

- `Authorization: Bearer <obli-session-token>`

Response:

```json
{
  "people": [
    {
      "id": "D-1",
      "name": "Nora Kim",
      "role": "RFI manager"
    }
  ]
}
```

Accepted shapes include a direct array, `people`, `directory`, `data.people`,
`data.directory`, or `data.items`. Accepted person aliases include `userID`,
`userId`, `fullName`, and `title`.

## RFI Endpoints

### `POST /api/procore/rfis`

Headers:

- `Authorization: Bearer <obli-session-token>`
- `Idempotency-Key: <stable-rfi-key>`

Request:

```json
{
  "localID": "11111111-1111-1111-1111-111111111111",
  "idempotencyKey": "stable-rfi-key",
  "subject": "Rebar conflict",
  "question": "Confirm direction.",
  "kind": "Question",
  "dueDate": "2026-01-01T00:00:00Z",
  "rfiManager": "Nora Kim",
  "rfiManagerProcoreID": "D-1",
  "assignees": "Elena Voss",
  "assigneeProcoreIDs": ["D-2"],
  "responsibleContractor": "",
  "specification": "03 30 00",
  "drawing": "S-204",
  "location": "Grid C4",
  "costCode": "",
  "costImpact": "",
  "scheduleImpact": "",
  "projectID": "P-2184",
  "companyID": "C-117",
  "attachmentLocalIDs": [],
  "acceptedAIContextRelatedRecordID": "RFI-0417",
  "loggedNote": "optional field note"
}
```

Response:

```json
{
  "rfi": {
    "id": "928812",
    "number": "RFI-777"
  }
}
```

Accepted shapes include root fields, `rfi`, `data`, or `data.rfi`. Accepted ID
aliases include `procoreID`, `procoreId`, and `id`. Accepted number aliases
include `procoreNumber`, `rfiNumber`, and `number`.

### `POST /api/procore/rfis/{rfiID}/attachments?company_id=...&project_id=...`

Headers:

- `Authorization: Bearer <obli-session-token>`
- `Idempotency-Key: <stable-attachment-key>`
- `Content-Type: multipart/form-data; boundary=...`

Multipart body:

- file field name: `attachment`
- filename: local filename, such as `photo.jpg`
- part content type: attachment MIME type, such as `image/jpeg`

Response:

```json
{
  "data": {
    "attachment": {
      "id": "ATT-777"
    }
  }
}
```

Accepted ID aliases include `procoreAttachmentID`, `procoreAttachmentId`,
`attachmentID`, `attachmentId`, and `id` at root, `attachment`, `data`, or
`data.attachment`.

### `GET /api/procore/rfis/{rfiID}/status?company_id=...&project_id=...`

Headers:

- `Authorization: Bearer <obli-session-token>`

Response:

```json
{
  "data": {
    "status": "answered",
    "ball_in_court": "Sam Carter",
    "response": "Proceed with revised embed plate placement.",
    "response_author": "Elena Voss",
    "responded_at": "2026-01-01T12:00:00Z"
  }
}
```

Accepted nesting includes root, `rfi`, `data`, and `data.rfi`. Accepted aliases
include `ballInCourt`, `ball_in_court`, `responseText`, `response`,
`responseAuthor`, `response_author`, `respondedAt`, and `responded_at`.

### `PATCH /api/procore/rfis/{rfiID}?company_id=...&project_id=...`

Headers:

- `Authorization: Bearer <obli-session-token>`
- `Idempotency-Key: <stable-note-key>`

Request:

```json
{
  "note": "AI context missed the revised embed detail.",
  "loggedNote": "AI context missed the revised embed detail.",
  "updateType": "field_note"
}
```

Any HTTP `2xx` is accepted.

## AI/Extraction Endpoints

### `POST /api/transcriptions`

Multipart body:

- file field name: `audio`

Returns a transcript and duration.

### `POST /api/rfi/extract`

Request includes `transcript`, `projectName`, `projectCode`,
`defaultRFIManager`, and a nested `project` object.

### `POST /api/procore/context`

Request shape matches extraction. Response should include context summary,
source label, and optional related Procore record ID.
