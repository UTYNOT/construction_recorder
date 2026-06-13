# Obli App Architecture

> Practical map of how the iOS app + local backend fit together. Pairs with
> [`obli-ios-rfi-app-plan.md`](obli-ios-rfi-app-plan.md) (product blueprint) and
> [`procore-integration-findings.md`](procore-integration-findings.md) (Procore
> API quirks + diagnostic process). Read this to orient before changing the
> capture → RFI → Procore flow.

## The core flow

```
record  →  transcribe  →  content gate  →  review  →  preview  →  submit/log to Procore
(local)    (backend)      (RFIContentGate)  (validate)            (sync queue, idempotent)
```

1. **Record** — capture runs **inline on the Record tab** (`RecordTabCapture` → `CaptureView`, driven by `@Observable RecordingController`): a centered mic over an idle waveform, tap to record **in place** (no screen change), tap to stop. Audio is saved to local storage *before* any network call; a `VoiceNote` + first `VoiceSegment` are persisted immediately (`AppRootView.handleRecordingResult`). ("Record more" from the edit screen still uses the full-screen `RecordingView`.)
2. **Transcribe** — `AppRootView.transcribeVoiceNote` calls the backend (`BackendAPIService.transcribeAudio` → `POST /api/transcriptions` → OpenAI). On failure the note stays local and the edit screen offers **Retry transcription**.
3. **Content gate** — `RFIContentGate.isReviewable` decides whether the transcript is actually an RFI (needs a subject, a question, and a high-confidence RFI field). If not, the note stays a plain voice note — Obli never fabricates an RFI from chatter. This is the "not automatic, only if detected" rule.
4. **Append / continue talking** — from the edit screen the user can **Record more** (`AppRoute.recordMore`); a new `VoiceSegment` is added, transcribed, and its text appended to the note's transcript, then the gate is re-run. Lets a non-RFI note be grown into an RFI without starting over.
5. **Review** — `ReviewRFIView` shows extracted fields with source/confidence chips and required-field validation (`RFIValidator`). The draft RFI graph is built by `RFIDraftFactory.makeDraftRFI` (pure, unit-tested, never fabricates subject/question).
6. **Preview → submit** — `PreviewRFIView` → enqueue a `SyncJob` and drive it through `SyncQueueProcessor` (idempotency keys, retries, offline-aware). Create RFI, then attachment + status + note jobs.

## Runtime modes

Selected in `AppEnvironment.live(config:)` from flags read by `RuntimeMode`/`AppConfig`
(env vars set in the Xcode scheme's Run action):

| Mode | Flags | Services used |
| --- | --- | --- |
| **Mock / preview** | `OBLI_BACKEND_ENABLED=0` (or test mode) | All `Fake*` services; seed projects + demo RFIs. |
| **Backend-only** | `OBLI_BACKEND_ENABLED=1`, `OBLI_PROCORE_ENABLED=0` | Real local transcription/extraction via `BackendAPIService`; `DisabledProcoreAPIClient` (no Procore); `FakeAuthService`. |
| **Procore** | `OBLI_BACKEND_ENABLED=1` (Procore **on by default** unless `OBLI_PROCORE_ENABLED=0`) | `BackendAPIService` + `BackendAuthService` (Keychain token store); real Procore projects/directory/RFIs. Seed/stale projects are purged + reconciled on connect. |

Tests force mock mode: the scheme's **Test action** sets `OBLI_TEST_MODE=1` and
`OBLI_PROCORE_ENABLED=0` with `shouldUseLaunchSchemeArgsEnv="NO"`, so they're
deterministic regardless of the Run config. `AppEnvironment.live` also returns
`.test` (all fakes, in-memory store) whenever `isObliTestMode` is true.

## Composition + navigation

- **`AppEnvironment`** (`App/AppEnvironment.swift`) — `@Observable` composition root holding every service behind a `Sendable` protocol (`ServiceProtocols.swift`). Every protocol has a fake in `Services/Fakes/FakeServices.swift`, so previews and tests run with no server.
- **`AppRouter`** (`App/AppRouter.swift`) — enum `AppRoute` (login → projectPicker → feed → recording/recordMore → voiceNoteEdit → review → preview → detail → logNote → settings) with a **back-history stack** (`push`/`back`/`reset`; `showFeed`/`showProjectPicker` clear it as roots).
- **`AppRootView`** is a **thin renderer**: it holds the SwiftData `@Query`s (for list re-render) and delegates every action to **`RFIWorkflowCoordinator`** (`App/RFIWorkflowCoordinator.swift`) — an `@Observable @MainActor` object that owns all handlers, sync orchestration, auth/session, transcription, attachment logic, and transient state. The coordinator reuses the view's `ModelContext` (bound in `.task`) and does its own `FetchDescriptor` reads. One voice note maps to a single RFI draft (re-review replaces the linked draft). Recordings/RFIs are independently deletable from the Activity tab.
- **Config** (`Configuration/`) — `AppConfig`/`RuntimeMode`; the backend base URL is a deployment switch via `APIBaseURLResolver` (env → Info.plist build setting → localhost), HTTPS in Release.
- **Models** (`Models/`) — SwiftData: `Project`, `VoiceNote`, `VoiceSegment`, `RFI`, `RFIField`, `Attachment`, `SyncJob`, `UserAccount`. In-memory store under test (`Construction_RecorderApp` detects test runs).
- **Design system** (`DesignSystem/`) — tokens + components; feature views never hardcode color/spacing/font. Semantics: amber = primary action only; mic green (ready) / red (recording); mono only for real data; no emoji.

## Procore login bridge (local dev)

The Procore OAuth redirect URI is registered as the **backend** (`http://localhost:8787/auth/procore/callback`), not the app's `obli://` scheme. So:

- App "Connect to Procore" → `POST /api/procore/oauth/start` (marks the state app-origin) → opens the Procore URL in Safari.
- Procore → backend `/auth/procore/callback` → exchanges the code, persists tokens to `.env`, then **302-redirects to `obli://auth/procore/callback?sessionToken=…`** for app-origin states (browser-origin states get the HTML project table).
- App `onOpenURL` → `BackendAuthService.completeProcoreOAuth` stores the session token and fetches `/api/auth/session` → `refreshProcoreProjects` loads the real projects.

The backend holds the Procore token server-side; the app's data calls (`/api/procore/*`) work off that. See the findings doc for the create/status/note specifics.

## Where things live

```
Construction_Recorder/
  App/            AppEnvironment, AppRouter, AppRootView, RFIDraftFactory
  Configuration/  AppConfig, RuntimeMode
  Models/         SwiftData domain models
  Persistence/    ModelContainerFactory, SeedData, ProjectSyncCoordinator
  Services/       BackendAPIService, BackendAuthService, KeychainAuthTokenStore,
                  SyncQueueProcessor, RFIContentGate, Local* services, Fakes/
  Features/       Auth, Projects, Feed, Recording, ReviewRFI, RFIDetail, Settings
  DesignSystem/   ObliColors/Typography/Spacing + Components/
backend/obli_api/ FastAPI: main.py (routes), procore_client.py, config.py
```

## Attachments (evidence + office responses)

- **Jobsite photos** added on a voice note are anchored to it via `@Relationship(inverse:)` on both `VoiceNote.attachments` and `RFI.attachments` (`Attachment` keeps a `voiceNote` and an `rfi` ref). `RFIDraftFactory` sets `rfi.attachments = voiceNote.attachments`, so the same file is evidence on the RFI without leaving the note — and survives draft replacement (deleting the old draft nullifies, doesn't cascade). All rows render the real image via `DesignSystem/Components/AttachmentThumbnail` (ImageIO downsample).
- **Markup:** picking a photo (or tapping an attachment) opens `PhotoMarkupView` (PencilKit) to circle/annotate; saving flattens onto the full-res image and persists a new file.
- **Management:** the reusable `AttachmentsEditor` (preview/delete/change/add) is used on the voice note and the RFI review screen (read-only on detail). Review-added photos attach straight to the RFI.
- **Upload to Procore** works (`SyncQueueProcessor` → `upload_rfi_attachment`): File Uploads slot → S3 → `PATCH rfi.question.attachments`. See findings doc.
- **Office responses** (PDF/screenshot replies) arrive on `RFIThreadEntry.attachments` from a status refresh. The bytes are fetched on demand through the backend proxy `GET /api/procore/rfis/{id}/attachments/{aid}` (token stays server-side) and shown in `QuickLookPreview`. RFI cards surface a "N files from the office" hint.

## Known gaps

- **In-app Procore OAuth** is not wired (redirect mismatch) — backend connect works; app login flow is the open functional gap for deployment.
- **Multi-segment audio playback** — "Record more" takes play back only the first segment.
