# Event Capture Bot

A Telegram bot that turns a casual message like "dentist thursday 3pm" into a Google Calendar event. It runs as an [n8n](https://n8n.io) workflow and uses a local LLM, so it costs nothing to run and your messages never leave your machine for a hosted AI service.

**Status:** Phase 1 (capture, parse, confirm, calendar) is complete. Reliability features and a dashboard are in progress; see the [roadmap](#roadmap).

[TODO: add a screenshot or short GIF of a Telegram chat: a message, the parsed event with the Confirm and Edit buttons, and the "added" reply. Save it in a `docs/` folder and link it here.]

## How it works

```mermaid
flowchart LR
  A[Telegram message] --> B[n8n workflow]
  B --> C["Ollama: Mistral Nemo 12B<br/>schema-enforced JSON"]
  C --> D{Validate}
  D -- invalid --> E[Reply with the reason]
  D -- valid --> F[Confirm / Edit buttons]
  F -- Confirm --> G[Google Calendar event]
  F -- Edit --> H[Ask for a corrected message]
```

1. **Capture.** You send the bot a message.
2. **Parse.** n8n sends the text to a local model through Ollama. The prompt includes today's date and the next seven dates in the Asia/Manila timezone, so words like "sunday" or "tomorrow" resolve correctly. The request enforces a JSON schema (title, start) at temperature 0.
3. **Validate.** A Code node turns the model's text into data and rejects anything unusable: malformed JSON, an unreadable date, or a time already in the past. The bot replies with the reason instead of saving anything.
4. **Confirm.** A valid event is held as pending, and the bot shows it with Confirm and Edit buttons. Nothing reaches the calendar without your approval.
5. **Calendar.** Confirm creates the Google Calendar event (default length: one hour).

## Tech stack

| Piece | Tool |
| --- | --- |
| Workflow engine | n8n Community Edition, self-hosted with Docker Compose |
| Language model | Ollama running `mistral-nemo:12b` |
| Chat interface | Telegram Bot API |
| Calendar | Google Calendar API (personal account) |
| Public webhook address | Cloudflare quick tunnel |

## What can go wrong

| Failure | How it shows up | What the system does |
| --- | --- | --- |
| A weekday resolves to a past date | "sunday brunch 10am" sent on a Tuesday came back as last Sunday | Validation rejects it with "That time is already past". The prompt now includes the next seven dates. [TODO: confirm the fix passes your test] |
| The model returns malformed JSON | The reply can't be parsed | A try/catch in the Code node replies "couldn't read this" instead of crashing |
| The tunnel address changes | Telegram stops delivering messages after a restart | Update `WEBHOOK_URL` in `.env`, run `docker compose up -d`, and republish the workflow. [TODO: delete this row if it didn't happen to you] |
| The same Confirm button is pressed twice | A duplicate calendar event | [TODO: describe how you handled it, or move this to the roadmap] |

## Test results

[TODO: fill in with real numbers, or delete this section until you have them.]

- Test set: [N] sample messages (relative dates, missing times, 12-hour and 24-hour times, vague phrases)
- Correctly parsed: [X] of [N]
- Known failures: [list the messages that still fail]

## Setup

**Prerequisites:** Docker Desktop, [Ollama](https://ollama.com), `cloudflared`, a Telegram account, and a Google Cloud project with the Calendar API enabled.

1. Clone the repo and copy the example settings:

   ```bash
   git clone https://github.com/SamuiKuma/event-capture.git
   cd event-capture
   cp .env.example .env
   ```

2. Pull the model:

   ```bash
   ollama pull mistral-nemo:12b
   ```

3. Create a bot with [@BotFather](https://t.me/BotFather) and keep the token for step 7.

4. Start the tunnel and copy the address it prints (`https://....trycloudflare.com`):

   ```bash
   cloudflared tunnel --url http://localhost:5678
   ```

5. Put that address in `.env`:

   ```
   WEBHOOK_URL=https://your-tunnel-address.trycloudflare.com
   ```

6. Start n8n and open http://localhost:5678:

   ```bash
   docker compose up -d
   ```

7. In n8n, import `workflows/event-capture.json`, then create two credentials: **Telegram** (the bot token) and **Google Calendar OAuth2** (from your Google Cloud OAuth client).
8. **Publish** the workflow and message your bot.

n8n reaches Ollama at `http://host.docker.internal:11434`. On Linux, add `extra_hosts: ["host.docker.internal:host-gateway"]` to the compose file.

## Security

- No secrets are stored in this repo. `.env` is git-ignored, and n8n keeps credentials in its own database, not in the exported workflow.
- [TODO: if you restricted the Telegram Trigger to your own chat ID, say so here. If not, do it before you publish, then keep this line.]

## Limitations

- The bot answers only while the host machine, Ollama, and the tunnel are running.
- The free tunnel address changes on every restart.
- Single user by design, with the timezone fixed to Asia/Manila.
- A local 12B model is less accurate than a hosted one on vague or messy messages.

## Roadmap

- [x] Phase 1: capture, parse, confirm, calendar
- [ ] Phase 2: retries, error alerts, a usage cap, duplicate detection, a run log, reminders and a morning digest
- [ ] Phase 3: a React and TypeScript dashboard on Supabase, with row-level security
- [ ] Later: voice notes, screenshots of posters, recurring events

## License

[TODO: add a license file, for example MIT, and name it here.]
