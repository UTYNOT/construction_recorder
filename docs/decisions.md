# Obli — Key Decisions Log

Running record of non-obvious decisions and *why*, so a new agent doesn't re-litigate
or undo them. Newest at top. Pairs with [`app-architecture.md`](app-architecture.md)
(how it's built) and [`procore-integration-findings.md`](procore-integration-findings.md)
(Procore API specifics). **Append a new entry whenever you make a decision that a future
agent could reasonably get wrong.**

---

### RFI detail: one question, replies-only conversation, honest attachments
- **Decision:** The detail screen shows a single **Question** card (the question + its Procore request attachments as chips); the old "Conversation" card became **Responses** (replies only + composer) — no more duplicated/stale question bubble. Attachment chips show **"Processing on Procore"** + are disabled when `can_be_viewed` is false (API-uploaded files), and downloads have a 20s timeout, so opening never hangs.
- **Why:** the standalone Question card and the conversation's first bubble disagreed after an edit, and opening a non-viewable (pointer) attachment hung.

### RFI number prefix is display-only; core fields partially sync
- **Decision:** `Project.rfiNumberPrefix` (Settings) drives `RFI.displayNumber` (prefix + zero-padded Procore number, "RFI-009") **in the app** — Procore controls its own numbering and ignores a per-RFI `prefix`. Added **Private** (toggle) + **Reference** (text) which **do** sync to Procore (validated). **Cost Code** + **RFI Stage** are surfaced as app fields but are Procore **ID references** (not free strings) so they don't push yet — documented for an ID-picker follow-up.
- **Why:** the user wanted "RFI-032" formatting + Procore field parity; this delivers what Procore actually supports and is honest about the rest. Delete-on-Procore was dropped: Procore exposes **no attachment delete endpoint** (404), so local delete stays local. See findings doc.

### App-wide Dynamic Type
- **Decision:** `ObliTypography` scales every helper with the user's iOS text size via `UIFontMetrics` (keeping designed base sizes), capped at the app root with `.dynamicTypeSize(...accessibility2)` so dense layouts hold.
- **Why:** accessibility for field users who increase system text size.

### Edits sync the question text; sync history speaks plain English
- **Decision:** `update_rfi` now also PATCHes `rfi.question.body` (validated: syncs to Procore and preserves the question's attachments), so editing an RFI in the app pushes the reworded question. The detail "Sync history"/timeline shows friendly phrases ("Submitted to Procore", "Pushed your edits", "Checked for office updates", "Uploaded a photo") + a plain state ("Done"/"Failed"), not internal op names or "Fetch Procore status for …" payload strings. Response-attachment chips show a friendly `displayName` (Photo/PDF/Attachment) instead of the prostore storage key.
- **Why:** the user reported edits not syncing and the sync trail reading as cryptic clutter.
- **Open (documented in findings):** API-uploaded attachments attach but store a non-viewable prostore *pointer* in the sandbox (5-byte upload → 26-byte ULID; `can_be_viewed:false`), while web-uploaded files download fine. The app now says "may still be processing on Procore" rather than erroring. Needs Procore finalization research / prod verification.

### Supabase is the backend datastore (gated, env-fallback)
- **Decision:** The backend now uses Supabase as its store via a thin PostgREST client (`supabase_store.py`, service-role key over httpx) — **gated** on `settings.supabase_enabled` (url + service-role key) so without it everything falls back to `.env` and dev/tests are unchanged. Procore tokens move out of `.env` into encrypted `procore_connections` (`token_store.py` + Fernet in `crypto.py`, keyed by `OBLI_TOKEN_ENC_KEY`); `get_valid_settings`/refresh/exchange go through the token store. RFI creates are idempotent via `rfi_submission_records.idempotency_key` (returns the stored Procore id, no duplicate across restarts/devices); `rfi_attachment_records` + `audit_events` are written best-effort; `procore_projects` cached on fetch. The **iOS app is unchanged** — it only talks to the backend's existing contract.
- **Why:** writing tokens to `.env` is single-user and unsafe on a hosted server; Supabase makes the backend deployable and persistent. Tokens are envelope-encrypted (schema forbids plaintext); the service-role key bypasses RLS (correct for backend writes) and never reaches the app. Identity: one Supabase `auth.users`/`user_profiles` owner is get-or-created via the admin API on connect, satisfying the `procore_connections.user_id` FK and staying forward-compatible with real multi-user.
- **Notes:** existing `.env` token keeps working until the next Procore connect migrates it into `procore_connections`. Deferred (pairs with in-app OAuth): Supabase Auth UI, `obli_sessions` multi-device, org/member RLS, directory/defaults caching.

### Workflow lives in `RFIWorkflowCoordinator`, not the view
- **Decision:** `AppRootView` (was ~1,100 lines) is now a thin renderer; all handlers, sync orchestration, auth/session, transcription, attachment logic, and transient state live in `@Observable @MainActor RFIWorkflowCoordinator` (`App/RFIWorkflowCoordinator.swift`). The view keeps `@Query` **for rendering only**; the coordinator reuses the view's `ModelContext` (bound once in `.task`) and does its own `FetchDescriptor` reads for logic. `obli.selectedProjectID` moved from `@AppStorage` to `UserDefaults` (same key) so session-restore is all in one place.
- **Why:** testability + deployment-readiness — the workflow is now unit-tested (`RFIWorkflowCoordinatorTests`) without a SwiftUI host. The view must keep `@Query` (it drives list re-render); the coordinator must **reuse the same context** (a second context would desync from `@Query` instances).

### API base URL is a deployment switch
- **Decision:** `APIBaseURLResolver.resolve` picks the backend URL: env `OBLI_API_BASE_URL` → Info.plist `OBLI_API_BASE_URL` (a per-config build setting: Debug=localhost, Release=hosted HTTPS) → localhost. The Info.plist value is guarded against the unexpanded `$(…)` literal. Release uses HTTPS (Supabase-hosted) so no ATS exception is needed; **replace the `https://YOUR-PROJECT.supabase.co` placeholder in the Release build setting before shipping.**
- **Why:** going from local dev to a deployed backend is a config flip, not a code change. No secrets ship in the app.

### RFI photo upload uses Procore's File Uploads flow
- **Decision:** `upload_rfi_attachment` does: `POST /rest/v1.1/companies/{cid}/uploads` → POST file to the returned signed S3 form → `PATCH /rfis/{id}` with `rfi.question.attachments=[uuid]` (the question **body is required**, or Procore 400s "body can't be blank"). It **appends**, so the app's one-job-per-photo model is fine. Validated live (PDF + PNG on RFI #6/#5; uploaded to RFIs 100711/100712).
- **Why:** the old `/rfis/{id}/attachments` 404s; top-level `rfi.attachments` is ignored and reply attachment fields are silently dropped. Evidence belongs on the Request, which is the question.

### Attachments are managed, not bolted on (AttachmentsEditor)
- **Decision:** A reusable `AttachmentsEditor` (preview via QuickLook, delete file+model, re-markup, add-photo) is used on the voice note and **the RFI review screen** (photos attach straight to the RFI there), and read-only on detail. Deleting removes the local file; post-upload it only drops the local reference (Procore copy stays).
- **Why:** photos were stuck on the recording with no way to preview/delete/replace and no review-screen section.

### Photo markup before attaching (PencilKit)
- **Decision:** Picking a jobsite photo opens `PhotoMarkupView` (PencilKit `PKCanvasView`, finger-friendly `drawingPolicy = .anyInput`, red pen default for circling) before it's attached; tapping an existing attachment re-opens markup. Save flattens the drawing onto the original-resolution image and persists a **new** file — new photo → `.addPhoto`, existing → `.replacePhoto(id, url)` (re-points the attachment, clears `thumbnailPath`/Procore upload state, deletes the old file). Cancel on a fresh pick still attaches the unmarked photo.
- **Why:** "Circle the area in question" makes an RFI far clearer than words. Persisting a new file (vs overwriting in place) changes `AttachmentThumbnail`'s `.task` id so the thumbnail refreshes. Markup runs in `VoiceNoteEditView`; model mutation stays in `AppRootView` via actions.

### Attachment paths are re-anchored by filename (survive reinstall)
- **Decision:** All attachment reads (thumbnail, preview, markup, upload) go through `AttachmentPaths.resolvedURL` — if the stored absolute path is gone, it re-anchors by filename under the current `Application Support/Attachments/`. Editing a *submitted* RFI now also queues uploads for new/changed photos (`uploadPendingAttachments`), not just the create path.
- **Why:** the app-container UUID changes on reinstall/sim-reset, so stored absolute paths broke (`fileExists == false`) → placeholder thumbnails *and* failed Procore uploads (the uploader couldn't read bytes). Review-added photos weren't reaching Procore on edit.

### Sync history shows milestones, not poll spam
- **Decision:** The detail timeline/Sync history collapses repeated `fetchStatus` polls to the newest, shows the Procore number once submitted, and hides retry counts unless something failed or retried >1.
- **Why:** routine status polls piled up as near-identical "Fetch status · 1 retry" rows, making the trail read as clutter.

### Attachments render from disk + are anchored to the voice note
- **Decision:** `AttachmentThumbnail` (DesignSystem) loads the real image from `Attachment.localFilePath` via ImageIO (downsampled, off-main); it replaced the static `Image(systemName:"photo")` placeholder in the review/edit/detail rows. `RFI.attachments`/`VoiceNote.attachments` now declare `@Relationship(inverse:)` (keypaths `\Attachment.rfi` / `\Attachment.voiceNote`); `RFIDraftFactory` sets `rfi.attachments = voiceNote.attachments`.
- **Why:** Photos never displayed (no screen ever read the file) and the RFI side of the relationship wasn't reliably populated, so the Edit-RFI screen showed no evidence. Anchoring to the voice note means deleting/replacing a draft RFI (nullify rule, not cascade) never loses the photo.

### View office response attachments via a backend proxy
- **Decision:** Each `RFIThreadEntry` carries `[RFIResponseAttachment]` (id/filename/contentType only). The app downloads bytes through `GET /api/procore/rfis/{id}/attachments/{aid}` (backend fetches the signed Procore URL with the access token server-side) to a temp file, shown in QuickLook (`QuickLookPreview`) for PDFs and images alike.
- **Why:** Procore answer/question `attachments[].url` is a signed URL that **requires the bearer token** (401 without) — so the token must stay server-side; the proxy resolves the attachment id within the RFI itself (no arbitrary-URL proxying → no SSRF). Validated live on sandbox RFI #6 (a PDF + a PNG). See findings doc.

### Record screen: centered mic, neutral depth, size-adaptive
- **Decision:** `VoiceButton`'s resting shadow is neutral slate, not a green glow (the colored halo read as a stray "highlight" bleeding into the card). The Record tab centers the mic with equal flexible spacers and drops the helper text + "View N recordings" link to the bottom, so the mic is the focal point near thumb reach; the capture card padding is trimmed so nothing clips on small iPhones (SE). Layout is Spacer-driven with no fixed total height → adapts SE→Pro Max.
- **Why:** foreman ergonomics + the recurring "weird green" feedback; the screen must work across the iPhone sizes a crew might carry.

### Color semantics: green is reserved
- **Decision:** Green (`fieldGreen` / `.green`) is only for the record mic and success/ready *status* (synced, responded, transcribed, online, Procore-ready). Neutral interactive controls (audio play button, attachment cards) use `blueprintBlue`/neutral slate. Empty "No location / No spec" chips are hidden rather than shown grey.
- **Why:** Stray green on the play button and attachment accents made styling feel random and diluted the mic semantic; decluttering empty chips cut noise the field user scans past.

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
