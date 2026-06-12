---
name: obli-ios-rfi-product
description: Use when planning, refining, or reviewing the Obli iOS voice-to-RFI product, including field-user workflows, information architecture, screen design, offline behavior, RFI review UX, Procore status tracking, and design-system alignment for a construction-native app.
---

# Obli iOS RFI Product

Use this skill to preserve Obli's product intent across chats without freezing the design system inside the skill.

## Source Priority

Treat local source files as authoritative in this order:

1. `Obli Design System/` for current brand, visual design, tokens, components, UI kit screens, and screen patterns.
2. `docs/obli-ios-rfi-app-plan.md` for product and engineering intent.
3. `references/product-brief.md` for a compact orientation only.
4. This `SKILL.md` for workflow and routing rules.

If the design system or project plan conflicts with this skill, follow the newer local source and update the skill later if needed.

## Required Reading

1. Read `references/product-brief.md`.
2. If working in the `Construction_Recorder` repo, also read `docs/obli-ios-rfi-app-plan.md`.
3. If visual/product decisions are involved, read `Obli Design System/readme.md` and the relevant current files instead of relying on remembered values:
   - `Obli Design System/_ds_manifest.json`
   - `Obli Design System/tokens/*.css`
   - `Obli Design System/components/**/*.jsx`
   - `Obli Design System/ui_kits/mobile/*.jsx`
   - `Obli Design System/templates/field-app/*.jsx`

## Product North Star

Build Obli as a field-first RFI capture app, not a form app.

The promise:

> Voice in, RFI out. Nothing lost. Nothing submitted blindly.

## Product Rules

- Keep the primary journey shallow: project, capture, review, submit/status.
- Treat offline as normal. Capture and drafts must work without network.
- Preserve original audio, transcript, extracted fields, user edits, attachments, and sync history.
- Require explicit review before creating or updating a Procore RFI.
- Make missing required fields obvious and actionable.
- Show source/provenance for every AI-filled field.
- Prevent wrong-project submission with visible project context and confirmation when needed.
- Design for gloves, sunlight, noise, interruptions, and one-handed use.

## Design System Handling

- Do not hard-code brand tokens or screen details from this skill.
- Read the current Obli design files before making product UI recommendations.
- Summarize design guidance from the current files when answering, and name which files drove the recommendation.
- If a new Obli design asset or token contradicts old guidance, use the new local asset/token and call out the change.

## Planning Output Shape

When asked for product planning, include:

- target users and their field context
- core workflow
- screen-by-screen plan
- offline/sync behavior
- RFI review requirements
- edge cases and recovery states
- MVP versus launch versus later scope
- acceptance criteria
