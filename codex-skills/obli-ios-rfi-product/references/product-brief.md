# Obli iOS RFI Product Brief

This is a compact orientation, not the visual source of truth. For brand, tokens, components, and current screen patterns, read the live `Obli Design System/` files in the repo. If this brief conflicts with the design system or `docs/obli-ios-rfi-app-plan.md`, follow the newer local source.

## Users

- Field employee: captures issues quickly while walking the site.
- Site manager or superintendent: reviews, approves, and submits RFIs.
- Project admin: configures defaults and Procore integration safety.

## Core Workflow

1. Sign in or connect Procore.
2. Select company and project.
3. View project feed with sync status.
4. Tap or hold green mic to record.
5. Save audio locally immediately.
6. Edit transcript or record more.
7. Add photos or attachments.
8. Obli extracts RFI fields.
9. User reviews required and optional fields.
10. User previews the Procore record.
11. User saves draft, submits/logs to Procore, or routes for manager approval.
12. App shows status timeline and sync health.

## Required Screens

- Login / Connect
- Project Picker
- Project Feed
- Recording
- Voice Note Edit
- RFI Review
- Preview
- RFI Detail / Status
- Settings

## Required RFI Review Fields

Required:

- subject
- question
- due date
- RFI manager
- assignees

Optional:

- location
- specification
- drawing
- responsible contractor
- cost code
- cost impact
- schedule impact

## Source Chips

Use these provenance labels:

- From note
- Procore
- Email
- Obli
- Edited
- Required

## Offline States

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

## Field Failure Cases

- mic permission denied
- no signal
- app killed during recording
- phone call interruption
- bad transcription
- bad extraction
- required field missing
- wrong project selected
- Procore auth expired
- Procore timeout
- attachment upload failed
- low storage
- duplicate issue

## MVP Scope

- native Obli shell
- mock login
- project picker
- project feed
- local audio recording
- transcript edit with fake transcript
- RFI review with validation
- save draft locally
- fake submit/sync states
- previews for main screens

## Launch Scope

- backend transcription
- RFI extraction
- Procore OAuth
- company/project/directory checks
- Procore RFI creation
- attachment upload
- offline sync queue
- idempotent retry
- Keychain token storage
- tests and release config
