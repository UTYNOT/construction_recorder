# Obli iOS RFI App Plan

## Purpose

Build Obli as a native SwiftUI iOS app for construction field teams. The app should let a site manager, superintendent, field engineer, or subcontractor capture a jobsite issue by voice, attach evidence, review the RFI fields Obli creates, and safely save or submit the RFI to Procore.

The product promise is:

> Voice in, RFI out. Nothing lost. Nothing submitted blindly.

This document is the durable project blueprint. Keep it current as implementation decisions change.

## Current Repository State

> Updated 2026-06-12. This section was stale (it described the starter app); the
> app and a local backend are now built. See [`app-architecture.md`](app-architecture.md)
> for the runtime map and [`procore-integration-findings.md`](procore-integration-findings.md)
> for Procore specifics.

- The iOS target is the full Obli app: design system, SwiftData domain models, feature screens (Auth → Projects → Feed → Recording → Voice note edit → Review → Preview → Detail → Settings), protocol-backed services with fakes, and a Swift Testing suite.
- A local **FastAPI backend** exists at `backend/obli_api/` (real OpenAI transcription/extraction; Procore OAuth + REST validated live against the sandbox for projects/directory/RFI create/status/note; attachment upload still open).
- The capture → transcribe → **content gate** → review → submit flow is implemented, including **record-more / append** to grow a non-RFI note into an RFI.
- Runtime modes (mock / backend-only / Procore) are selected by scheme env flags; tests force deterministic mock mode.
- The real product direction still lives in `Obli Design System/`.
- `.env` holds local server + Procore/OpenAI/Supabase config, is gitignored, and must remain uncommitted. OAuth tokens are persisted there server-side during local dev.

## Product Principles

1. Field-first, not form-first.
2. Local-first, because jobsites often have weak or no signal.
3. Preserve original audio, transcript, extracted fields, edits, attachments, and sync history.
4. Require explicit review before anything goes to Procore.
5. Make sync and failure states visible, recoverable, and calm.
6. Keep navigation shallow and one-handed.
7. Follow Obli design semantics: green ready mic, red recording mic, amber primary action, light-first surfaces, mono data.

## Source Of Truth And Modularity

Keep the project modular so brand and design guidance can change without rewriting implementation memory.

Source priority:

1. `Obli Design System/` is the live source of truth for brand, visual design, tokens, component behavior, and screen patterns.
2. This plan captures product and engineering intent, but should defer to the current design system for styling and UI details.
3. `codex-skills/` should route future agents to this plan and the design system instead of freezing design rules inside skill text.
4. SwiftUI implementation should translate design tokens through a native `DesignSystem/` layer, not scatter hard-coded colors, spacing, or typography across feature screens.

When the design system changes, future work should read the changed design files first and update the native design layer accordingly.

## Primary Users

### Field Employee

Needs to capture an issue quickly while walking the site, often with gloves, noise, glare, and limited attention.

Core needs:

- Big recording control.
- Fast photo attachment.
- Clear project context.
- Offline capture.
- Minimal typing.
- Confidence that the note was saved.

### Site Manager / Superintendent

Needs to review, correct, approve, and submit RFIs without creating bad records.

Core needs:

- Required-field validation.
- Project and company confirmation.
- Manager approval mode.
- Status timeline.
- Procore sync clarity.

### Project Admin

Needs control over defaults and integration safety.

Core needs:

- Default RFI manager.
- Cost codes and spec sections.
- Assignee/distribution defaults.
- Procore company/project checks.
- Audit trail.

## Core User Journey

1. User signs in or connects Procore.
2. User selects company and project.
3. User lands on project feed with RFI status and sync strip.
4. User taps or holds the green mic.
5. App records audio with timer, waveform, and clear red recording state.
6. App saves audio locally immediately.
7. User edits transcript, deletes bad segment, records more, or adds attachments.
8. Backend transcribes audio and extracts structured RFI fields.
9. User reviews required fields and AI-filled optional fields.
10. User previews the Procore RFI.
11. User saves draft, sends/logs to Procore, or routes for manager approval.
12. App tracks captured, drafted, submitted, awaiting response, responded, and closed states.

## Information Architecture

Recommended app structure:

- Auth / connection
- Project picker
- Project feed
- Capture overlay
- Voice note edit
- RFI review
- Preview
- RFI detail and status timeline
- Settings

Keep top-level navigation shallow. The feed and capture affordance should be the center of the app.

## Key Screens

### Login / Connect

Purpose: establish user identity and optional Procore connection.

Required states:

- Username/password mock or local login for early builds.
- Connect to Procore.
- Procore disconnected.
- Auth expired.
- Login error.

### Project Picker

Purpose: prevent wrong-project filing.

Required content:

- Project name.
- Company/project ID context.
- User role.
- Phase/level.
- Open and pending counts.
- Last synced time.

Safeguard: if user starts recording in one project and switches before submit, show an explicit project confirmation.

### Project Feed

Purpose: show active work and sync health.

Required content:

- Sync strip: all synced, pending sync, no signal, sync failed.
- Filters: All, Open, In review, Drafts, Synced, Failed.
- RFI cards with status badge, RFI number, title, location, spec, due date, ball-in-court, attachment count.
- Floating or docked mic.

### Recording

Purpose: capture jobsite voice note safely.

Required content:

- Red recording indicator.
- Large timer.
- Live waveform.
- Stop button.
- Cancel with confirmation if audio exists.
- Partial transcript when available.
- Low audio/noise warning.

Rules:

- Save audio to local storage before network calls.
- Do not create an RFI from empty audio.
- Handle interruptions and backgrounding deliberately.

### Voice Note Edit

Purpose: let user fix speech recognition before extraction.

Required content:

- Audio segment list.
- Play each segment.
- Edit transcript.
- Delete segment.
- Record more.
- Add photos.
- Continue to extraction.

### RFI Review

Purpose: show what Obli created and what still needs user input.

Required sections:

- Summary banner: "Obli filled X fields from your note."
- Required fields: subject, question, due date, RFI manager, assignees.
- Optional fields: location, specification, drawing, contractor, cost code, cost impact, schedule impact.
- Source chips: From note, Procore, Email, Obli, Edited, Required.
- Confidence states for uncertain extraction.
- Private toggle if supported by Procore mapping.

Do not enable submit until required fields pass validation.

### Preview

Purpose: let user see the record that will be created in Procore.

Required actions:

- Save draft.
- Send to Procore.
- Log to Procore for request-type RFIs.
- Back to edit.

### RFI Detail / Status

Purpose: track the RFI after creation.

Required content:

- RFI number and Procore ID.
- Status badge.
- Timeline: captured, drafted, submitted, awaiting response, response received, closed.
- Ball-in-court.
- Voice note playback.
- Transcript.
- Attachments.
- Open in Procore.
- Retry sync or resync.

### Settings

Purpose: manage account, integrations, and defaults.

Required content:

- Connected accounts.
- Procore connection status.
- Project defaults.
- Search sources: Procore, email later.
- Logout.
- Delete local drafts/recordings.

## Native iOS Architecture

Use a single app target first. Avoid extracting Swift packages until the app stabilizes.

Recommended folders:

```text
Construction_Recorder/
  App/
    ConstructionRecorderApp.swift
    AppEnvironment.swift
    AppRouter.swift
    AppLifecycleCoordinator.swift
  DesignSystem/
    ObliColors.swift
    ObliTypography.swift
    ObliSpacing.swift
    Components/
  Models/
    Project.swift
    VoiceNote.swift
    VoiceSegment.swift
    RFI.swift
    RFIField.swift
    Attachment.swift
    SyncJob.swift
    UserAccount.swift
  Features/
    Auth/
    Projects/
    Feed/
    Recording/
    ReviewRFI/
    RFIDetail/
    Settings/
  Services/
    AudioRecorderService.swift
    SpeechTranscriptionService.swift
    RFIExtractionService.swift
    ProcoreAPIClient.swift
    AuthService.swift
    SyncService.swift
    AttachmentStore.swift
    NetworkMonitor.swift
  Persistence/
    ModelContainerFactory.swift
    SeedData.swift
    Migrations.swift
  Configuration/
    AppConfig.swift
    Secrets.example.xcconfig
```

## SwiftData Models

Replace the starter `Item` model with domain models.

### Project

- local id
- Procore project id
- Procore company id
- name
- address
- role
- phase
- default RFI manager
- last sync timestamp

### VoiceNote

- local id
- project
- created by
- created at
- duration
- local audio URL
- transcript
- state
- associated RFI

### VoiceSegment

- voice note
- segment index
- duration
- local audio URL
- transcript
- created at

### RFI

- local id
- idempotency key
- optional Procore id
- optional Procore number
- project
- kind: question or request
- subject
- question
- status
- due date
- RFI manager
- assignees
- contractor
- spec
- drawing
- location
- cost impact
- schedule impact
- ball-in-court
- timestamps

### RFIField

- RFI
- key
- value
- source: voice, Procore, email, Obli, user, missing
- confidence
- required flag
- edited by user flag

### Attachment

- RFI or voice note
- local file URL
- thumbnail URL
- MIME type
- upload state
- optional Procore attachment id
- metadata: timestamp, project, uploaded by

### SyncJob

- operation type
- entity id
- idempotency key
- payload snapshot or pointer
- retry count
- last error
- next retry timestamp
- state

### UserAccount

- auth provider
- display name
- email
- Procore account metadata

Do not store access tokens in SwiftData. Use Keychain.

## View Models

Use `@Observable` or `ObservableObject` view models per feature. Keep UI on the main actor and make service work async/cancellable.

- `AuthViewModel`
- `ProjectsViewModel`
- `FeedViewModel`
- `RecordingViewModel`
- `ReviewRFIViewModel`
- `RFIDetailViewModel`
- `SettingsViewModel`

All services should be protocol-backed so previews and tests can use fakes.

## Recording Stack

Use `AVAudioSession` plus `AVAudioEngine` or `AVAudioRecorder`.

MVP can use `AVAudioRecorder` for simpler file recording. Prefer `AVAudioEngine` for launch-quality waveform metering, live buffers, and future streaming transcription.

Required behavior:

- Request microphone permission before first capture.
- Configure and activate audio session on start.
- Persist audio immediately to app support directory.
- Meter audio levels for waveform.
- Save a `VoiceNote` before transcription/extraction.
- Observe interruptions and route changes.
- Deactivate audio session on stop/cancel.

Handle:

- permission denied
- phone call / Siri interruption
- Bluetooth disconnect
- app backgrounding
- low storage
- empty or clipped audio
- crash during capture

## Backend Architecture

The iOS app should not call OpenAI directly. It should call an Obli server that owns secrets, OpenAI calls, and Procore integration.

### Local Environment

The repo root `.env` currently defines:

- `OPENAI_API_KEY`
- transcription and transcript sync URLs
- server `PORT`
- transcription audio speed
- title and RFI extraction models
- Procore sandbox credentials and IDs

Keep this server-side only.

### API Endpoints

Recommended endpoints:

```text
GET  /health
POST /api/transcriptions
POST /api/rfi/extract
POST /api/sync/transcripts
POST /api/procore/oauth/start
GET  /auth/procore/callback
GET  /api/procore/projects
GET  /api/procore/directory
POST /api/procore/rfis
PATCH /api/procore/rfis/:id
POST /api/procore/rfis/:id/attachments
GET  /api/procore/rfis/:id/status
```

### Server Responsibilities

- Keep OpenAI and Procore secrets off-device.
- Transcribe audio.
- Extract structured RFI fields.
- Return field source and confidence.
- Validate required Procore fields.
- Manage Procore OAuth tokens.
- Refresh expired tokens.
- Create and update RFIs.
- Upload attachments.
- Provide idempotency for RFI creation.
- Redact logs.
- Return typed errors the iOS app can act on.

## Procore Integration Plan

Keep `PROCORE_ENABLED=false` until sandbox integration is proven.

Enable in this order:

1. OAuth start and callback.
2. Access and refresh token persistence.
3. Token refresh.
4. Company lookup and validation.
5. Project lookup and validation.
6. Directory lookup for RFI managers and assignees.
7. Cost code/spec/drawing lookup if available.
8. RFI create in sandbox.
9. Attachment upload.
10. RFI status fetch.
11. Idempotent retry after timeout.

Every submit request should include:

- local draft id
- idempotency key
- project id
- company id
- user id
- validated RFI fields
- attachment references

## Offline And Sync

Offline is a normal state.

Record states:

- recording
- saved locally
- transcribing
- extraction failed
- draft
- ready to sync
- syncing
- synced
- sync failed
- conflict

Rules:

- User can record without network.
- Audio, transcript, draft fields, attachments, and sync jobs are local before network calls.
- Sync queue retries with exponential backoff.
- Sync jobs use idempotency keys.
- Failed attachment uploads remain attached locally.
- Feed shows pending count and last sync time.
- User can retry, edit, or delete failed drafts.

## Design System Translation

Port Obli tokens to SwiftUI:

- Safety amber: `#D48E11`
- Blueprint slate neutral ramp.
- Brick red: open, overdue, recording stop.
- Field green: ready mic, answered, closed.
- Caution yellow: pending, in review.
- Blueprint blue: synced, Procore, info.

Native components:

- `ObliButton`
- `ObliIconButton`
- `ObliBadge`
- `ObliTag`
- `ObliCard`
- `ObliTextField`
- `VoiceButton`
- `WaveformView`
- `SyncStrip`
- `SourceChip`
- `AppHeader`

Voice button semantics:

- Green idle/ready.
- Red recording/stop.
- Amber must not be the record button color.

Typography:

- Bundle Archivo and JetBrains Mono if licensing/assets are available.
- Use system sans and system monospaced as a temporary fallback.
- Use mono for RFI numbers, timestamps, spec codes, grids, durations, and all-caps labels.

## Permissions

Required:

- Microphone.

Likely required:

- Camera.
- Photo library or add-only photos.
- Speech recognition if using Apple speech directly.

Optional:

- Location for auto-tagging site context.
- Notifications for RFI response updates.
- Background audio only if recording in background is an explicit product decision.

Every permission needs:

- pre-permission context
- denied state
- Settings deep link
- recovery flow

## Security And Privacy

- Never ship OpenAI API keys in iOS.
- Never commit real Procore secrets.
- Store OAuth tokens in Keychain.
- Redact audio, transcripts, RFI text, tokens, and PII from logs.
- Protect local audio and attachments at rest.
- Provide user/admin deletion controls.
- Use HTTPS outside local development.
- Use correlation IDs for debugging without sensitive payloads.

## Failure Modes To Design For

| Failure Mode | Required Response |
| --- | --- |
| Mic denied | Show recovery UI and Settings link. Do not fake recording. |
| No signal | Save draft locally and queue sync. |
| App killed during recording | Preserve saved segment or recover partial recording. |
| Phone call interruption | Stop or pause safely and offer resume/discard. |
| Bad transcription | Let user replay and edit transcript. |
| Bad extraction | Show source/confidence and allow edits. |
| Required field missing | Disable submit and show exact missing fields. |
| Wrong project | Confirm project before submit. |
| Procore auth expired | Reauth without losing draft. |
| Procore timeout | Retry idempotently without duplicate RFI. |
| Attachment upload failed | Keep local attachment with retry/remove. |
| Low storage | Warn before recording and fail gracefully. |
| Duplicate issue | Later: suggest similar RFI before submit. |

## Accessibility Requirements

- 44pt minimum touch targets.
- VoiceOver labels for all controls.
- Status must use text plus icon/dot, not color alone.
- Dynamic Type support.
- Reduced Motion support for waveform/pulse animations.
- Primary actions must remain visible and tappable at large text sizes.
- Full capture-to-submit path should be possible with VoiceOver.

## Test Strategy

### Unit Tests

- Required field validation.
- RFI status transitions.
- Sync retry/idempotency.
- Config loading.
- Token storage boundaries.
- Attachment state machine.
- Recording state machine.
- Error mapping.

### Integration Tests

- SwiftData in-memory draft creation.
- Migration tests.
- Fake URL protocol API responses.
- Offline queue drain.
- Procore token refresh simulation.

### UI Tests

- First-run permissions.
- Login/project selection.
- Record and save draft.
- Edit transcript.
- Add attachment.
- Fill missing RFI Manager.
- Submit offline.
- Restore signal and sync.
- Reopen status detail.

### Manual Device Tests

- Real iPhone recording.
- Jobsite noise playback.
- Bluetooth headset.
- Airplane Mode.
- Weak LTE.
- App force kill during capture.
- Phone call/Siri interruption.
- Low storage.
- Large photo attachment.
- Expired OAuth token.

## MVP Scope

Build first:

1. Native Obli shell and design system.
2. Mock login and project picker.
3. RFI feed with mock data.
4. Local voice recording and saved audio.
5. Transcript edit screen with fake transcript.
6. RFI review screen with required-field validation.
7. Save draft locally.
8. Fake submit/sync states.
9. API client stubs.
10. Previews for all major screens.

MVP should prove the local workflow before real Procore writes.

## Launch Scope

Add for launch readiness:

- Real backend transcription.
- RFI extraction.
- Procore OAuth.
- Project/company/directory checks.
- RFI create/update.
- Attachment upload.
- Offline sync queue.
- Idempotent retry.
- Keychain token storage.
- Test targets and CI.
- Real app icon and launch branding.
- Info.plist permission strings.
- Release config and signing.

## Later Enhancements

- Manager approval workflow.
- Duplicate RFI detection.
- Drawing/spec lookup.
- Photo annotation.
- Push notifications.
- Email search.
- Admin defaults.
- Web dashboard parity.
- Analytics dashboard.
- Multi-project batch sync.

## Implementation Sequence

1. Stabilize Xcode project foundation.
2. Add folder structure and app environment.
3. Add design tokens and reusable SwiftUI components.
4. Replace `Item` with domain SwiftData schema.
5. Add preview seed data.
6. Build auth/project/feed/detail shell.
7. Build recording service and recording screen.
8. Add voice note edit and attachment capture.
9. Add RFI review/preview.
10. Add fake backend services.
11. Add real backend endpoints.
12. Add Procore OAuth and sandbox validation.
13. Add sync queue and idempotency.
14. Harden permissions/lifecycle/security.
15. Add tests and release polish.

## Completion Criteria

The app is working when a field user can:

1. Select the correct project.
2. Record a voice note with no network.
3. Close and reopen the app without data loss.
4. Edit the transcript.
5. Attach a photo.
6. Fill missing required fields.
7. Regain signal.
8. Submit exactly one Procore RFI.
9. See a clear status trail afterward.
