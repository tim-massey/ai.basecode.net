# Clients

How to point each **Client** at the gateway. Every Client has its own **Virtual Key**; get it on a machine with the repo and age key:

```bash
just client-show <client>           # e.g. just client-show opencode
just client-add <client> [budget]   # new Client, all models, default $30/month
just client-remove <client>         # delete its key and config entry
```

On other machines, paste the key in by hand. Virtual Keys only work against the gateway, which only accepts connections from the LAN.

| Client | Gateway route | Models it may use | Setup |
|---|---|---|---|
| Claude Code | `/anthropic` | Your Claude **Subscription** (Passthrough), plus `bedrock/claude-*` | [claude-code.md](claude-code.md) |
| OpenCode | `/v1` (OpenAI-compatible) | `bedrock/claude-{opus,sonnet,haiku}`, `vertex/gemini-{pro,flash}` | [opencode.md](opencode.md) |
| Aider | `/v1` (OpenAI-compatible) | same as OpenCode | [aider.md](aider.md) |
| gemini-cli | `/genai` (Gemini API) | `gemini/*` (free-tier AI Studio key) | [gemini-cli.md](gemini-cli.md) |
| Antigravity CLI (`agy`) | `/genai` (Gemini API) | `gemini/*` (free-tier AI Studio key) | [agy.md](agy.md) |
| sensory-quest | `/v1` (OpenAI-compatible, incl. `/v1/audio/speech` and `/v1/audio/transcriptions`) | `elevenlabs/*` speech, sound effects and transcription, any `vertex/*` and `bedrock/*` model | [sensory-quest.md](sensory-quest.md) |

**Claude Desktop is not a Client.** It talks directly to Anthropic with your own login. Pointed at a gateway, Claude Desktop only makes paid, pay-per-token API calls; it cannot do **Subscription Passthrough** to Anthropic, so routing it here would bill per token instead of using your **Subscription**.

Model names are always `<provider>/<Model Alias>`, e.g. `bedrock/claude-sonnet`. `GET https://ai.basecode.net/v1/models` with a Client's key lists exactly what that key may use.

## When the gateway is down

Each page has an **escape hatch**: how to run that Client directly against its Provider until the gateway is back. Check the gateway first with `just smoke`.
