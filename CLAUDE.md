# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Obli — a native SwiftUI iOS app for construction field teams: "Voice in, RFI out." Users record a voice note on a jobsite, the backend transcribes it and extracts structured RFI fields, the user reviews/edits, then saves a draft or submits to Procore. Local-first: audio, transcripts, drafts, and sync jobs persist locally before any network call.

The Xcode project/target is named `Construction_Recorder`; the product brand is Obli.

## Commands

Build and test via `xcodebuild` (single scheme: `Construction_Recorder`):

```sh
# Build
xcodebuild -project Construction_Recorder.xcodeproj -scheme Construction_Recorder \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# Run all tests
xcodebuild -project Construction_Recorder.xcodeproj -scheme Construction_Recorder \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test

# Run a single test (Swift Testing; use -only-testing with suite or test name)
xcodebuild ... test -only-testing:Construction_RecorderTests/RFIValidationTests
```

Tests use the Swift Testing framework (`import Testing`, `@Test`, `#expect`), not XCTest. iOS deployment target is 26.5.

## Source-of-Truth Priority

1. `Obli Design System/` — live source of truth for brand, tokens, components, and screen patterns (HTML/CSS/JS reference kit, not Swift).
2. **`docs/app-architecture.md`, `docs/decisions.md`, `docs/procore-integration-findings.md`** — how the app actually works now, the key decisions + reasoning, and Procore API specifics. Read these first; if a doc conflicts with the code, the code wins (fix the doc).
3. `docs/obli-ios-rfi-app-plan.md` — original product/engineering blueprint (parts are historical).
4. `codex-skills/` — agent routing docs; defer to the sources above.

**Keep docs current (part of "done"):** when you make a non-obvious decision append it to `docs/decisions.md` (decision + why); when behavior/flow changes update `docs/app-architecture.md`; new Procore quirks → `docs/procore-integration-findings.md`. Stale docs waste the next agent's time.

## Architecture

Single app target. Composition root is `AppEnvironment` (Construction_Recorder/App/AppEnvironment.swift), an `@Observable` container of protocol-backed services injected through SwiftUI. Two presets: `.preview` (all fakes) and `.live` (real local services + `BackendAPIService`).

- **Services** (`Services/ServiceProtocols.swift`): all services are `Sendable` protocols — `AuthService`, `ProcoreAPIClient`, `SyncService`, `NetworkMonitor`, `AudioRecorderService`, `SpeechTranscriptionService`, `RFIExtractionService`, `ProcoreContextService`, `AttachmentStore`. Every protocol has a fake in `Services/Fakes/FakeServices.swift` used by previews and tests. `BackendAPIService` implements the transcription/extraction/Procore protocols by calling a local Obli server (`http://127.0.0.1:8791`, set in `Configuration/AppConfig.swift`). There is no backend server code in this repo.
- **Models** (`Models/`): SwiftData domain models — `Project`, `VoiceNote`, `VoiceSegment`, `RFI`, `RFIField`, `Attachment`, `SyncJob`, `UserAccount` — registered in `Persistence/ModelContainerFactory.swift`. Tests and test runs use an in-memory store (the app detects test runs in `Construction_RecorderApp.swift`).
- **Navigation**: enum-based `AppRoute` driven by `@Observable AppRouter` (`App/AppRouter.swift`), rendered by `AppRootView`. Flow: login → project picker → feed → recording → voice note edit → RFI review → preview → detail.
- **Features** (`Features/`): one folder per screen (Auth, Projects, Feed, Recording, ReviewRFI, RFIDetail, Settings).
- **DesignSystem** (`DesignSystem/`): native translation of Obli tokens (`ObliColors`, `ObliTypography`, `ObliSpacing`) and components (`ObliButton`, `ObliBadge`, `ObliCard`, `VoiceButton`, `WaveformView`, `SyncStrip`, `SourceChip`, etc.). Never hardcode colors/spacing/fonts in feature views — go through this layer.

## Key Rules

- **Design semantics**: safety amber `#D48E11` is for the primary action only; the mic/voice button is green when ready and red while recording — never amber. Monospaced type for data (RFI numbers, spec codes, timestamps, durations). No emoji, no pure-black surfaces.
- **Local-first**: save audio/drafts locally before any network call; sync jobs carry idempotency keys; never create an RFI from empty audio; require explicit review (required-field validation via `RFIValidator`) before anything goes to Procore.
- **Secrets**: the repo-root `.env` (OpenAI/Procore config) is server-side only and gitignored — never commit it, never put API keys in the iOS app. OAuth tokens belong in Keychain, not SwiftData.
- Keep services protocol-backed with fakes so previews and tests work without a server.
