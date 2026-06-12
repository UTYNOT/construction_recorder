# Obli — Design System

> **Obli** is a construction-native tool that lets site teams capture **voice notes** to create, update, and pull information from **Procore** — including automatic **RFI** generation. Speak naturally on the jobsite ("north stair landing, rebar conflict at grid C4"); Obli structures it into the right Procore record.

This repository is the Obli design system: brand foundations, design tokens, reusable React components, and high-fidelity UI kits for the field app and the web dashboard.

---

## Sources

The only source material provided was the **Obli logomark** (`uploads/D48E11.png` → `assets/obli-mark*.png`) and the product description above. There was **no codebase or Figma file** attached. The visual system below is derived from the mark (a white ring + amber "signal" dot), the product's voice-first construction context, and conventions of modern field-construction software (Procore, Fieldwire, Raken). If a brand book, Figma library, or product repo exists, attach it and this guide should be reconciled against it.

---

## The brand in one paragraph

Obli is **operational, industrial, and built to move** — the visual equivalent of a construction sign. Discipline comes from a clean, near-monochrome **blueprint-slate** neutral system; action comes from a single signature **safety amber** (`#D48E11`, the dot in the mark). Surfaces stay **light and airy** for sunlight legibility on site. A **monospace data layer** (RFI numbers, spec codes, grid locations, timestamps) gives every screen the precision of a jobsite document. The product is **light-first**: amber lives on light surfaces, never as orange-on-black.

---

## CONTENT FUNDAMENTALS

How Obli writes.

- **Voice & person.** Direct and plainspoken, like a foreman who respects your time. Address the user as **you**; Obli refers to itself as **Obli** ("Obli drafted this RFI"), never "I" or "we" inside the product.
- **Tone.** Confident, calm, operational. Short declaratives. No hype, no exclamation marks. "Voice in, RFI out." "Works offline. Syncs when you're back in signal."
- **Casing.** Sentence case for UI labels, buttons, and headings ("New from voice", "Send to Procore"). **ALL-CAPS only** for the mono micro-labels/eyebrows (tracked at `0.14em`) — e.g. `LOCATION`, `SPEC SECTION`, `TODAY`. Buttons are sentence case, never all-caps.
- **Domain language.** Use real construction terms: RFI, spec section (CSI codes like `03 30 00`), grid/column reference (`C4 / L2`), ball-in-court, submittal, pour, stringer, embed plate. Reference drawings as `S-204 · Rev 3`.
- **Numbers & IDs are data.** Always set RFI numbers, spec codes, grids, dates, durations, and costs in the **mono** face with tabular figures: `RFI-0428`, `08:42`, `0:37`, `$12,400`.
- **No emoji.** The product never uses emoji. Status is shown with colored dots, badges, and icons — not faces.
- **Microcopy examples.**
  - Empty state: "No open RFIs. Tap the mic to capture one."
  - Sync strip: "All RFIs synced to Procore · 2 min ago"
  - Toast: "RFI-0429 created in Procore"
  - Capture hint: "Hold to talk"

---

## VISUAL FOUNDATIONS

**Color.** One signature — **safety amber `#D48E11`** (the mark's dot) — used sparingly for the primary action, brand moments, and selection. Everything else is the **blueprint-slate** neutral ramp (`--n-0` → `--n-950`), cool and professional. The product is **light-first**: amber sits on white/paper surfaces. **Avoid amber-on-black** — the orange/black pairing reads as hazard tape and is off-brand. A `[data-theme="dark"]` / `.obli-dark` deep-slate theme exists for special cases, but is not the default and should not be paired heavily with amber. Workflow status has its own fixed semantics: **brick red** = open/overdue, **caution yellow** = pending/in review, **field green** = answered/closed (and the "ready" capture state), **blueprint blue** = info/synced/Procore. On amber, text is deep slate (`--on-primary`), never white.

**Type.** Two families. **Archivo** (a sturdy grotesque, signage lineage) for everything human-readable — display at 700–800 weight with tight tracking (`-0.02 to -0.03em`), body at 400–500. **JetBrains Mono** for the entire data layer and the tracked all-caps eyebrows. The pairing reads as "industrial document + clear instruction." Base body is 16px; never below 24px on slides.

**Spacing & layout.** 4px base grid (`--space-*`). Field-glove touch targets ≥ 44px (`--tap-target`). Generous white space; content-forward, low chrome. Fixed elements: the mobile **capture dock** (mic) pinned bottom-center behind a background-color gradient scrim; the web **sidebar** (240px) and **detail drawer** (400px).

**Backgrounds.** Flat color only — **no gradients as décor**, no photographic hero washes, no textures or patterns. The one permitted gradient is a *protection scrim* (e.g. the mobile dock fading the list edge). Imagery, when present, is the user's own jobsite photos — never illustration. **Never draw brand imagery in SVG**; use real assets or placeholders.

**Corners & cards.** Modest, utilitarian radii — `--radius-md (6px)` for controls, `--radius-lg (10px)` for cards; nothing pill-soft except true pills (badges, the mic). Cards = `1px` border (`--border`) + `--shadow-sm` on a white surface; an optional **3px left accent bar** carries a status color. No "rounded card + colored left border only" tropes beyond that disciplined accent.

**Borders & shadows.** Hairline `1px` slate borders do most of the structural work. Shadows are soft and low (`--shadow-xs/sm/md`), neutral-tinted, never glossy. Focus = a 3px amber ring (`--shadow-focus`).

**Motion.** Quick and mechanical, never bouncy. Durations `120/180/260ms`; easing `--ease-out` (`cubic-bezier(.2,.8,.2,1)`). Fades and short translates (≤ 2px press nudge). The two signature motions: the **record pulse** (`obli-pulse`, a red expanding ring) and the **live waveform** (`obli-wave`, bars scaling on the Y axis). Respect `prefers-reduced-motion`.

**States.** Hover = a step-darker fill (primary → `--primary-hover`) or a slate tint on ghost/secondary. Press = a step-darker still **plus** `translateY(1px)` (the mic scales `0.96`). Disabled = 45% opacity, no pointer. Transparency/blur is used sparingly — only the iOS device chrome uses glass; product surfaces are solid for legibility.

**Voice color semantics.** The capture control is **green when ready/idle** ("go"), **red while recording** ("stop"), echoing a two-state hardware metaphor. Amber stays the brand/action color elsewhere; it is not the record button.

---

## ICONOGRAPHY

- **System:** **Lucide-style** line icons — 2px stroke, 24px grid, round caps/joins. This matches the clean, technical feel without bespoke illustration.
- **Implementation:** a curated subset ships **in the component bundle** as `<Icon name="…" />` (see `components/icon/Icon.jsx`, names in `ICON_NAMES`). Field/RFI-relevant glyphs are included: `mic`, `mic-off`, `file-text`, `sync`, `refresh`, `map-pin`, `hard-hat`, `clock`, `check-circle`, `building`, `alert-triangle`, `paperclip`, `camera`, `send`, etc. For static HTML you can also pull full **Lucide** from CDN — keep the 2px stroke weight to match.
- **Substitution flag:** Obli had no proprietary icon set provided, so Lucide is used as the closest clean line-icon match. If Obli has (or commissions) custom icons, replace the `PATHS` map in `Icon.jsx`.
- **Status is iconographic too:** colored dots (6–8px) and `Badge` pills do most status signaling. **No emoji, no unicode-glyph icons.**

---

## INDEX / MANIFEST

**Root**
- `styles.css` — global entry point (consumers link this). `@import`s only.
- `readme.md` — this guide.
- `SKILL.md` — Agent-Skill front matter for use in Claude Code.
- `assets/` — `obli-mark.png` (transparent), `obli-mark-black.png` (original), `obli-mark-white.png` (knockout).

**Tokens** (`tokens/`, all reachable from `styles.css`)
- `fonts.css` — Archivo + JetBrains Mono (Google Fonts CDN — see Caveats).
- `colors.css` — amber scale, blueprint-slate ramp, status colors, semantic aliases, dark theme.
- `typography.css` — families, weights, type scale, tracking.
- `spacing.css` — spacing/radius/border/shadow/motion/layout/z-index.
- `base.css` — element resets, helpers (`.obli-label`, `.obli-mono`, `.obli-display`), component interaction states, keyframes.

**Components** (`components/`) — `window.ObliDesignSystem_…`
- `core/` — `Button`, `IconButton`, `Input`, `Badge`, `Card`, `Avatar`, `Tag`, `Switch`.
- `icon/` — `Icon`, `ICON_NAMES`.
- `voice/` — `VoiceButton` (signature), `Waveform`.

**UI kits** (`ui_kits/`)
- `mobile/` — Obli field app: feed → voice capture → RFI draft → Procore sync (`index.html`, iOS frame).
- `web/` — Obli RFI dashboard: sidebar, RFI log table, detail drawer (`index.html`).

**Foundation cards** (`guidelines/`) — specimen `.html` for the Design System tab (Colors, Type, Spacing, Brand).
