# Obli iOS RFI Implementation Brief

This is a compact technical orientation, not the visual source of truth. For current brand, tokens, component behavior, and screen patterns, read the live `Obli Design System/` files in the repo. If this brief conflicts with the design system or `docs/obli-ios-rfi-app-plan.md`, follow the newer local source.

## Recommended Folders

```text
Construction_Recorder/
  App/
  DesignSystem/
  Models/
  Features/
    Auth/
    Projects/
    Feed/
    Recording/
    ReviewRFI/
    RFIDetail/
    Settings/
  Services/
  Persistence/
  Configuration/
```

## SwiftData Models

- `Project`
- `VoiceNote`
- `VoiceSegment`
- `RFI`
- `RFIField`
- `Attachment`
- `SyncJob`
- `UserAccount`

Important fields:

- local IDs
- Procore IDs
- idempotency keys
- status fields
- created/updated timestamps
- source/confidence for extracted fields
- sync attempt metadata

## Services

- `AudioRecorderService`
- `SpeechTranscriptionService`
- `RFIExtractionService`
- `ProcoreAPIClient`
- `AuthService`
- `SyncService`
- `AttachmentStore`
- `NetworkMonitor`

Make services protocol-backed and injectable through `AppEnvironment`.

## Native Components

Create native equivalents based on the current Obli design-system files, not from stale memory:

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

## Recording

Use `AVAudioSession` with `AVAudioRecorder` for a simple MVP or `AVAudioEngine` for richer metering/streaming.

Required handling:

- microphone permission
- audio interruptions
- app backgrounding
- Bluetooth route changes
- low storage
- crash-safe local file persistence
- waveform metering

## Backend Endpoints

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

## Procore Enablement Order

Keep `PROCORE_ENABLED=false` until:

1. OAuth callback works.
2. Token refresh works.
3. Company ID is verified.
4. Project ID is verified.
5. Directory lookup works.
6. RFI manager lookup works.
7. Sandbox RFI creation works.
8. Attachment upload works.
9. Retry does not duplicate RFIs.

## Security

- Never ship `OPENAI_API_KEY` in iOS.
- Never commit real Procore secrets.
- Use Keychain for tokens.
- Redact transcripts, audio paths, RFI text, PII, and tokens from logs.
- Use HTTPS outside local dev.

## Permissions

Required:

- microphone

Likely:

- camera
- photo library or add-only photos
- speech recognition if using Apple Speech

Optional:

- notifications
- location
- background audio only by explicit product decision

## Tests

Add tests for:

- required-field validation
- recording state transitions
- sync retry and idempotency
- attachment upload states
- SwiftData draft persistence
- migration behavior
- config loading
- token storage boundaries
- typed API error mapping
