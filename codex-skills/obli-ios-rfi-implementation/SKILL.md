---
name: obli-ios-rfi-implementation
description: Use when implementing, refactoring, or reviewing the Obli iOS voice-to-RFI app in SwiftUI, including SwiftData models, native design-system components, audio recording, backend APIs, Procore OAuth/RFI sync, offline queues, security, permissions, tests, and Xcode launch readiness.
---

# Obli iOS RFI Implementation

Use this skill when coding the native Obli app or its backend integration without freezing design details inside the skill.

## Source Priority

Treat local source files as authoritative in this order:

1. `Obli Design System/` for current brand, visual design, tokens, components, UI kit screens, and screen patterns.
2. `docs/obli-ios-rfi-app-plan.md` for product and engineering intent.
3. `references/implementation-brief.md` for compact technical orientation only.
4. This `SKILL.md` for implementation workflow and routing.

If the design system or project plan conflicts with this skill, follow the newer local source and update the skill later if needed.

## Required Reading

1. Read `references/implementation-brief.md`.
2. If working in the `Construction_Recorder` repo, read `docs/obli-ios-rfi-app-plan.md`.
3. Inspect current Swift files before editing. The starter files may still be:
   - `Construction_Recorder/Construction_RecorderApp.swift`
   - `Construction_Recorder/ContentView.swift`
   - `Construction_Recorder/Item.swift`
4. For visual work, read `Obli Design System/readme.md` and relevant current files before coding:
   - `Obli Design System/_ds_manifest.json`
   - `Obli Design System/tokens/*.css`
   - `Obli Design System/components/**/*.jsx`
   - `Obli Design System/ui_kits/mobile/*.jsx`
   - `Obli Design System/templates/field-app/*.jsx`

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


