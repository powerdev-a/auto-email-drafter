# Auto Email Draft — v1 Product Requirements

**Version:** 1.0 (v1 / MVP) · **Status:** In build

## 1. Overview

Auto Email Draft is a web application that acts as a personal email **ghostwriter
and triage assistant**. It connects to a user's Gmail account, learns their
writing voice from their sent mail, and automatically prepares reply drafts in
that voice. The user reviews, lightly edits, and sends. The app improves weekly
by learning from the edits the user makes.

**Positioning:** an assistant, not an emailer. Not an inbox replacement or mail
client — it presents one focused task at a time and recedes when not needed.

**Vision:** *Your inbox, handled — triaged, drafted in your voice, returning your
time to you, getting a little smarter every day.*

**v1 goal:** prove the core loop — connect Gmail → learn voice → generate a draft
that sounds like the user → save it to Gmail Drafts → learn from edits.

## 2. Scope

### In scope (v1)
- Google/Gmail OAuth sign-in and account connection
- Background sync of sent + received mail
- Voice learning via embeddings/RAG over sent mail (pgvector)
- AI draft generation for incoming threads needing a reply
- Writing drafts to the user's Gmail Drafts folder
- Web UI: Today, Threads, Drafts review, Voice, Insights, Settings
- Edit-capture feedback loop (draft vs. sent)
- Light/dark mode, responsive (desktop + mobile browser)
- Basic insights (emails handled, estimated time saved)

### Out of scope (deferred)
- Auto-sending (draft-only by design)
- Outlook / non-Gmail providers
- Native iOS/Android apps
- Calendar / scheduling integration
- Team / shared voice profiles
- Billing / Stripe (later milestone)
- Real-time Gmail push (polling in v1; push later)

### Assumptions
- Standard Gmail / Google Workspace accounts.
- Runs under Google OAuth "testing" mode with a limited whitelist (≤100) during
  v1 while security verification proceeds in parallel.
- An LLM provider (OpenAI by default) is available; an offline fallback exists
  for development.

## 3. Users & stories

Target user: busy professionals who send a high volume of similar replies
(founders, consultants, sales, recruiters, support, solo operators).

| ID | As a… | I want to… | So that… |
|----|-------|-----------|----------|
| US-1 | new user | sign in with Google in one click | I start with no friction |
| US-2 | user | have it learn how I write | drafts sound like me |
| US-3 | user | see ready-made reply drafts | I don't start from a blank page |
| US-4 | user | review/edit then send | I stay in control of every message |
| US-5 | user | have drafts appear in Gmail Drafts | I can also send from Gmail |
| US-6 | user | clear pending replies in one guided flow | I reach inbox-zero fast |
| US-7 | user | see it learning from my edits | I trust it's improving |
| US-8 | user | disconnect / delete my data | I keep control of my privacy |

## 4. Functional requirements

### Authentication
- FR-1.1 Sign in via Google OAuth 2.0 (OmniAuth).
- FR-1.2 Minimum scopes: `gmail.readonly` + `gmail.compose` (+ profile/email).
- FR-1.3 Tokens encrypted at rest (Active Record Encryption); auto-refreshed.
- FR-1.4 Users can disconnect, revoking access and deleting tokens.

### Email sync
- FR-2.1 On connect, import recent sent mail (default ≤400 messages) for the voice corpus.
- FR-2.2 Periodically poll for new incoming threads (background jobs).
- FR-2.3 Track sync state; avoid reprocessing.

### Triage
- FR-3.1 Classify incoming threads into needs-reply vs. no-action.
- FR-3.2 Generate a one-line summary for threads needing a reply.
- FR-3.3 Only needs-reply threads enter the drafting queue.

### Voice learning
- FR-4.1 Embed sent emails into a vector store (pgvector).
- FR-4.2 Derive a style profile (length, greeting, sign-off, formality, notes).
- FR-4.3 Update the corpus as new sent mail and edits arrive.

### Draft generation
- FR-5.1 Generate one reply draft per needs-reply thread.
- FR-5.2 Use incoming context + retrieved similar past replies (RAG) + style profile.
- FR-5.3 Generate in a background job; stream/refresh into the UI (Turbo).
- FR-5.4 Mirror drafts into the user's Gmail Drafts, correctly threaded.
- FR-5.5 Never auto-send.
- FR-5.6 Show a calm voice-match indicator + number of examples used.
- FR-5.7 Lightweight re-draft instructions (e.g. warmer / briefer / firmer).

### Review, edit, send
- FR-6.1 Inline editing with autosave.
- FR-6.2 Accept & send / Save to Gmail drafts / Dismiss / Regenerate.

### Feedback loop
- FR-7.1 On edit-before-send, store `(generated, final)` as a `DraftEdit`.
- FR-7.2 Edits feed retrieval examples + style profile.
- FR-7.3 Learning is strictly per-user.

### Screens
- FR-8.1 **Today** — guided, one-card-at-a-time queue (signature experience).
- FR-8.2 **Threads** — calm list with triage filters (no dense grid).
- FR-8.3 **Drafts** — pending review/send (surfaced via Today + Threads).
- FR-8.4 **Voice** — the learned style profile + improvement trend.
- FR-8.5 **Insights** — emails handled, estimated time saved.
- FR-8.6 **Settings** — account, connection, privacy/data controls, appearance.

## 5. Non-functional requirements
- **Performance:** draft generation streams quickly; core screens < 1s.
- **Reliability:** idempotent, retrying background jobs; one failure never blocks the queue.
- **Security/privacy:** encrypted tokens + TLS; Google API Limited Use compliance;
  least-privilege scopes; data export + deletion; LLM used under no-training terms where available.
- **Usability/design:** assistant-not-emailer; warm paper palette; serif display +
  Inter body; light/dark; responsive; WCAG AA; reduced-motion respected.
- **Scalability:** provider adapter (Outlook later); LLM adapter for swappability.

## 6. Architecture

- **Backend/web:** Rails 8, Hotwire (Turbo + Stimulus), Tailwind CSS v4
- **Database:** PostgreSQL 17 + pgvector (`neighbor`)
- **Background jobs:** Solid Queue (database-backed; no Redis)
- **Auth:** OmniAuth (`omniauth-google-oauth2`)
- **Gmail:** `google-apis-gmail_v1`
- **LLM:** OpenAI via an internal adapter (offline fallback in dev)

> Note: v1 uses Solid Queue instead of Sidekiq+Redis to reduce infrastructure and
> align with modern Rails defaults.

## 7. Data model

| Model | Purpose |
|---|---|
| `User` | Google identity + profile |
| `EmailAccount` | encrypted tokens, sync cursor/status |
| `Message` | cached thread/message metadata + triage result |
| `StyleSample` | a past sent email + embedding (vector) |
| `StyleProfile` | summarized voice traits |
| `Draft` | generated draft, status, voice-match score |
| `DraftEdit` | generated vs. final → improvement signal |
| `Insight` | weekly emails handled + time saved |

## 8. Success metrics (beta)

| Metric | Target |
|---|---|
| Activation (connect + ≥1 draft) | ≥ 80% |
| Draft acceptance (sent with ≤ small edits) | ≥ 50% |
| Edit magnitude trend | downward |
| Week-4 retention | ≥ 40% |
| Time saved per active user / week | ≥ 1 hour |

## 9. Build milestones

| Phase | Deliverable |
|---|---|
| 0 — Foundation | Rails app, Postgres+pgvector, Solid Queue, Google OAuth, encrypted tokens, design system |
| 1 — Read | Gmail sync (sent + incoming), thread list/view |
| 2 — Draft | LLM adapter, generation, write to Gmail Drafts, streamed UI |
| 3 — Voice | pgvector RAG, style profile, voice-match indicator |
| 4 — Feedback & Today | DraftEdit capture, guided Today queue, basic Insights |
| 5 — Polish | Responsive/mobile, dark mode, accessibility, settings/data controls |
