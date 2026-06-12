---
name: obli-design
description: Use this skill to generate well-branded interfaces and assets for Obli — a construction-native, voice-first tool that turns site voice notes into Procore records and RFIs. Contains essential design guidelines, colors, type, fonts, assets, and UI kit components for prototyping or production.
user-invocable: true
---

Read the `readme.md` file within this skill, and explore the other available files.

If creating visual artifacts (slides, mocks, throwaway prototypes, etc.), copy assets out and create static HTML files for the user to view. If working on production code, you can copy assets and read the rules here to become an expert in designing with this brand.

If the user invokes this skill without any other guidance, ask them what they want to build or design, ask some questions, and act as an expert designer who outputs HTML artifacts _or_ production code, depending on the need.

## Quick orientation

- **Global CSS:** link `styles.css` (it `@import`s all tokens + fonts). Everything is driven by CSS custom properties — never hardcode hex.
- **Signature:** safety amber `#D48E11` for the primary action only; blueprint-slate neutrals everywhere else; deep slate `--n-950` for dark surfaces (avoid pure black). Mono (JetBrains Mono) for all data — RFI numbers, spec codes, grids, timestamps.
- **Voice metaphor:** the capture control is **green when ready / red while recording**. Amber is not the record button.
- **Type:** Archivo (display/body) + JetBrains Mono (data + tracked all-caps eyebrows).
- **Components:** load `_ds_bundle.js`, then `const { Button, Badge, Icon, VoiceButton, Waveform, … } = window.<Namespace>` (run the design-system check to get the exact namespace).
- **Don'ts:** no emoji, no decorative gradients, no hand-drawn brand SVG, no all-caps buttons, no pure-black surfaces.

See `readme.md` → CONTENT FUNDAMENTALS, VISUAL FOUNDATIONS, and ICONOGRAPHY for the full rules, and `ui_kits/` for real screen recreations to copy from.
