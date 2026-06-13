# Obli — Key Decisions Log

Running record of non-obvious decisions and *why*, so a new agent doesn't re-litigate
or undo them. Newest at top. Pairs with [`app-architecture.md`](app-architecture.md)
(how it's built) and [`procore-integration-findings.md`](procore-integration-findings.md)
(Procore API specifics). **Append a new entry whenever you make a decision that a future
agent could reasonably get wrong.**

---

### RFIs are a two-way Procore record, not fire-and-forget
- **Decision:** After submit, the RFI Detail shows the full Procore conversation (`RFI.thread`, populated on status refresh from `questions[].answers[]`), supports adding a comment (posts a Procore reply), editing fields (PATCH), and reopening.
- **Why:** Real RFIs involve back-and-forth with the office; a one-shot submit + single "response" field didn't match reality, and users were hard-stuck on review mistakes.
- **Notes:** `update_rfi` patches only safe top-level fields (subject, due_date, location, manager, assignees) — **not** the question body (it lives under `questions` with answers; use a reply for clarifications). Post-submit actions key off "exists in Procore" (`procoreID`/`procoreNumber`), not open/closed status, so Reopen re-enables everything.

### Per-project defaults + Procore pickers with manual fallback
- **Decision:** `Project` stores user defaults (RFI manager+ID, assignee+IDs, saved locations, contractor, spec), edited in Settings. New RFIs prefill with precedence **extracted value → project default → Procore directory default → empty** (`RFIDraftFactory`). People/location fields are pickers from live Procore people, with a manual type fallback when offline.
- **Why:** Objective is the simplest path to write an RFI; re-typing people every time was clunky and error-prone (Procore needs a *valid* manager ID).
- **Notes:** Manager picker sources from `potential_rfi_managers` (not the general directory) so it can never produce an invalid submit.

### One voice note → exactly one RFI
- **Decision:** `continueToReview` replaces an existing *draft* RFI for the note (re-derives from the edited transcript); if the note already has a *submitted* RFI, it opens that RFI's detail instead of creating a duplicate.
- **Why:** Editing a transcript and re-continuing was spawning duplicate drafts/RFIs.

### Content gate before creating an RFI
- **Decision:** `RFIContentGate` only routes to RFI review when the transcript yields a subject, a question, and a high-confidence RFI field; otherwise it stays a plain voice note (still listed in Activity).
- **Why:** Core promise — never fabricate an RFI from chatter ("voice in, RFI out, nothing submitted blindly"). Every recording is still kept and viewable/deletable.

### Procore is ON by default when the backend is enabled
- **Decision:** `RuntimeMode.isObliProcoreEnabled` defaults true when backend is on and not under test, unless `OBLI_PROCORE_ENABLED=0`.
- **Why:** Relying on the Xcode scheme env var was fragile (the running app silently fell back to mock/backend-only mode, showing seed projects). Procore is the product's whole purpose. Tests/preview explicitly disable it.

### Backend-hosted OAuth bridge (redirect → `obli://`)
- **Decision:** The Procore redirect URI points at the **backend** (`localhost:8787/auth/procore/callback`). For app-initiated flows the callback 302-redirects to `obli://auth/procore/callback?sessionToken=…`; the app stores it and calls `/api/auth/session`. Browser-initiated flows get an HTML project table.
- **Why:** Keeps OpenAI/Procore secrets server-side; the registered redirect is the backend, so the app can't receive the code directly. Tokens persist to the gitignored `.env`.

### Sandbox ↔ production is one switch
- **Decision:** `PROCORE_ENV` (sandbox|production) derives the API + OAuth base URLs (`config.procore_env_defaults`); explicit `PROCORE_*_URL` still override. The iOS app needs no change to go live.
- **Why:** Modularity — moving to a real Procore account later should be a config flip + re-auth, not a code change.

### Procore RFI-create payload shape (learned from live 400s)
- **Decision:** Create uses `rfi.question` as a **singular `{body}` object**, a **required `rfi_manager_id`** from `potential_rfi_managers`, and **≥1 `assignee_ids`** (fall back to the manager).
- **Why:** Discovered by reading raw Procore 400 bodies; see findings doc for the iteration. Don't "simplify" these back.

### Inline capture on the Record tab
- **Decision:** Recording happens in place on the Record tab (`RecordingController` + `CaptureView`) — centered mic over an idle waveform, tap to record, no screen change. ("Record more" still uses the full-screen `RecordingView`.)
- **Why:** The old auto-recording screen-push felt jarring; users wanted the waveform shown before recording.

### Navigation uses an `AppRouter` history stack
- **Decision:** `AppRouter` has `push`/`back`/`reset`; `showFeed`/`showProjectPicker` are root resets. Back works consistently through voiceNoteEdit → review → preview → detail.
- **Why:** The flat enum router hardcoded each screen's back target (Review's ✕ jumped to the feed), so users got stuck.

### Test bundle runs serially
- **Decision:** Scheme `TestableReference parallelizable="NO"` + `@Suite(.serialized)` on the audio suite.
- **Why:** `AVAudioRecorder`/`AVAudioSession` tests flaked under parallel cloned simulators (passed in isolation). Deterministic full-suite runs matter for verification.

### Deferred / out of scope (intentionally)
- Procore **attachment upload** (`/rfis/{id}/attachments` 404s; needs prostore flow) and **viewing response attachments** (PDFs/screenshots) — need Procore attachment-API research.
- **Multi-segment audio playback** (a "Record more" take plays back only the first segment).
- **`AppRootView` → coordinators** extraction (it's ~1000 lines); `RFIDraftFactory`, `RecordingDisplayPolicy`, `VoiceNoteActionPolicy`, `RFIContentGate` were pulled out as testable units instead.
