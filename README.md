# Auto Email Draft

An AI email **ghostwriter and triage assistant** — not another inbox. It connects
to your Gmail, learns your writing voice from your sent mail, and prepares reply
drafts in your voice straight into your Gmail Drafts. You review, tweak, and send.
It gets a little sharper every week by learning from your edits.

> Design principle: **an assistant, not an emailer.** One calm card at a time,
> generous whitespace, warm paper tones — never a dense inbox grid.

## Stack

- **Ruby on Rails 8** (Hotwire: Turbo + Stimulus), **Ruby 4.0**
- **PostgreSQL 17 + pgvector** (voice/RAG similarity search via the `neighbor` gem)
- **Solid Queue** for background jobs (no Redis needed)
- **Tailwind CSS v4** design system
- **Google OAuth 2.0** + Gmail API (`gmail.readonly`, `gmail.compose`)
- Provider-agnostic **LLM adapter** (OpenAI by default; offline fallback for dev)

## Prerequisites

```bash
brew install ruby postgresql@17 pgvector node
brew services start postgresql@17   # or run pg_ctl manually
```

Ruby is keg-only on Homebrew; put it (and the gem bin dir) on your PATH:

```bash
export PATH="/opt/homebrew/opt/ruby/bin:$HOME/.gem/ruby/4.0.0/bin:/opt/homebrew/opt/postgresql@17/bin:$PATH"
export GEM_HOME="$HOME/.gem/ruby/4.0.0"
gem install rails
```

## Setup

```bash
bundle install
cp .env.example .env        # add Google + OpenAI keys (optional for demo)
bin/rails db:create
bin/rails db:create
bin/rails db:create       # creates a demo user to explore the UI
```

Active Record Encryption keys (for encrypting OAuth tokens) live in Rails
credentials. They are already configured for this repo; for a fresh clone run
`bin/rails db:encryption:init` and add the output to `bin/rails credentials:edit`.

## Run

```bash
bin/dev            # starts Puma + Tailwind watcher (foreman)
# or:
bin/rails tailwindcss:build && bin/rails server
```

Visit http://localhost:3000.

- **Without credentials:** click **"Explore the demo →"** on the sign-in page (or
  visit `/dev/demo`) to browse the seeded UI. Drafting runs in an offline
  "Fallback" mode so everything is clickable.
- **With credentials:** click **Continue with Google** to connect a real Gmail
  account. The app imports your sent mail, learns your voice, triages your inbox,
  and drafts replies.

## Configuration

Set these in `.env` (loaded by dotenv) or Rails credentials:

| Variable | Purpose |
|---|---|
| `GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` | Google OAuth app (enable Gmail API; redirect URI `/auth/google_oauth2/callback`) |
| `OPENAI_API_KEY` | LLM drafting + embeddings. Omit to use the offline fallback. |
| `LLM_PROVIDER` | `openai` (default) or `fallback` |

## How it works

1. **Connect** — Google OAuth; encrypted tokens stored on `EmailAccount`.
2. **Learn voice** — `OnboardingSyncJob` imports sent mail → `StyleSample`s →
   embeddings (pgvector) → a `StyleProfile`.
3. **Triage + draft** — `SyncInboxJob` pulls the inbox, `TriageService` flags
   replies needed, `GenerateDraftJob` composes a reply via `DraftComposer`
   (retrieves similar past replies + style notes → LLM) and mirrors it to Gmail
   Drafts.
4. **Improve** — when you edit a draft before sending, a `DraftEdit` captures the
   diff. Smaller edits over time = the app sounding more like you.

### Key paths

```
app/services/llm/            Provider-agnostic LLM adapter (+ offline fallback)
app/services/gmail/          Gmail client, sync, message parser, draft writer
app/services/voice/          Profile builder + pgvector retriever
app/services/draft_composer.rb   Orchestrates RAG + prompt → in-voice draft
app/services/triage_service.rb   Needs-reply classification + summaries
app/jobs/                    Onboarding, inbox sync, draft generation, embedding
app/assets/tailwind/application.css   Design tokens (colors, fonts, components)
```

## Screens

- **Today** — the signature one-card-at-a-time review queue
- **Threads** — calm list filtered by "Needs you"
- **Voice** — what the app has learned about how you write
- **Insights** — time reclaimed, weekly trend
- **Settings** — connection, privacy/disconnect, appearance

## Privacy

Draft-only — the app never sends without you. Tokens are encrypted at rest.
Disconnecting from Settings revokes access and deletes stored tokens. See
`REQUIREMENTS.md` for the full v1 specification.
