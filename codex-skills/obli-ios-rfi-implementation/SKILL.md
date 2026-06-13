---
name: obli-ios-rfi-implementation
description: Use when implementing, refactoring, or reviewing the Obli iOS voice-to-RFI app in SwiftUI, including SwiftData models, native design-system components, audio recording, backend APIs, Procore OAuth/RFI sync, offline queues, security, permissions, tests, and Xcode launch readiness.
---

# Obli iOS RFI Implementation

Use this skill when coding the native Obli app or its backend integration without freezing design details inside the skill.

## Current state (2026-06): the app is BUILT — read before editing

The app + a local FastAPI backend are implemented and working against the Procore
**sandbox** (connect → record → transcribe → content-gate → review → submit → live
status / thread / post-submit edit). Jobsite photos render as real thumbnails and can
be **marked up** (PencilKit — circle the area), previewed, deleted, and changed
(reusable `AttachmentsEditor`), and **upload to the Procore RFI** (File Uploads →
S3 → `PATCH rfi.question.attachments`, validated). Office **response attachments**
(PDFs/screenshots) are viewable via a backend download proxy + QuickLook. The
workflow lives in `App/RFIWorkflowCoordinator.swift` (`AppRootView` is a thin
renderer), and the API base URL is a deployment switch (`APIBaseURLResolver`:
env → Info.plist build setting → localhost). It is **not** a starter project.
Onboard by reading, in order:

1. `docs/app-architecture.md` — runtime modes, the record→gate→review→submit flow, the
   append/segment model, the `AppRouter` history stack, the backend→`obli://` login bridge.
2. `docs/decisions.md` — key decisions + reasoning (don't undo these without cause).
3. `docs/procore-integration-findings.md` — exact Procore API shapes/quirks + the sandbox→prod switch.
4. The Swift files you're about to touch (composition root `App/AppEnvironment.swift`;
   routing `App/AppRootView.swift` + `App/AppRouter.swift`). Backend: `backend/obli_api/`.

Run the backend with `npm run api` (uvicorn :8787); connect Procore at
`http://localhost:8787/auth/procore/connect`. Build/test:
`xcodebuild -project Construction_Recorder.xcodeproj -scheme Construction_Recorder -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test`.

## Source Priority

Treat local source files as authoritative in this order:

1. `Obli Design System/` for current brand, visual design, tokens, components, UI kit screens, and screen patterns.
2. `docs/app-architecture.md`, `docs/decisions.md`, `docs/procore-integration-findings.md` for how the app works now and why.
3. `docs/obli-ios-rfi-app-plan.md` for original product/engineering intent (parts are now historical).
4. `references/implementation-brief.md` and this `SKILL.md` for workflow/routing.

If a doc conflicts with the code, the **code wins** — fix the doc.

## Required Reading

1. The four "Current state" docs above.
2. For visual work, read `Obli Design System/readme.md` and relevant current files before coding:
   - `Obli Design System/_ds_manifest.json`
   - `Obli Design System/tokens/*.css`
   - `Obli Design System/components/**/*.jsx`
   - `Obli Design System/ui_kits/mobile/*.jsx`
   - `Obli Design System/templates/field-app/*.jsx`

## Keep the docs current (every session)

Before finishing a change, update the living docs so the next agent onboards fast:
- New non-obvious decision or tradeoff → **append to `docs/decisions.md`** (decision + why).
- Behavior/flow/architecture changed → update `docs/app-architecture.md`.
- New Procore quirk or endpoint → update `docs/procore-integration-findings.md`.
- This onboarding/"Current state" section drifted → fix it here.

Treat this as part of "done," not optional. Stale skill/docs are how future agents waste time.

## Implementation Principles

- Build native SwiftUI.
- Prefer local-first data flow: create local draft before network calls.
- Save audio before transcription, extraction, or Procore submission.
- Keep OpenAI and Procore secrets server-side.
- Store OAuth tokens in Keychain, not SwiftData.
- Use protocol-backed services for previews and tests.
- Make Procore RFI creation idempotent.
- Add recoverable error states before adding polish.
- Do not bypass the current Obli design system.
- Do not scatter hard-coded colors, spacing, typography, or component behavior across feature screens; translate the live design system through a native `DesignSystem/` layer.

## Recommended Sequence

1. Create app foundation and folder structure.
2. Port Obli design tokens/components.
3. Replace starter `Item` with domain SwiftData models.
4. Add preview seed data and fake services.
5. Build auth, project picker, feed, and detail shell.
6. Build recording service and recording screen.
7. Add transcript edit and attachments.
8. Add RFI review and preview validation.
9. Add backend API client abstractions.
10. Add real transcription/extraction endpoints.
11. Add Procore OAuth and sandbox checks.
12. Add sync queue, idempotency, and attachment upload.
13. Harden permissions, lifecycle, security, and tests.

## Completion Gate

Do not call the app flow complete until a user can:

1. select the correct project
2. record with no network
3. close and reopen without data loss
4. edit transcript
5. attach photo
6. fill required fields
7. regain signal
8. submit exactly one Procore RFI
9. able to have the ai agent retreieve information from procore if it's there
10. see a status trail afterward
11. either see the response form the ai agent or see the response from the person
12. if the user doesn;t like the ai context/it's not right be able to log a rfi note still


