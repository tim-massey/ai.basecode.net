# OpenCode

Pay-per-token Claude (Bedrock) and Gemini (Vertex) through the gateway's OpenAI-compatible route, on the `opencode` Virtual Key.

## Setup

Put the key in your shell profile:

```bash
export AIGW_VK_OPENCODE=<opencode Virtual Key>
```

`~/.config/opencode/opencode.json`:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "aigw/bedrock/claude-sonnet",
  "small_model": "aigw/bedrock/claude-haiku",
  "provider": {
    "aigw": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "aigw",
      "options": {
        "baseURL": "https://aigw.basecode.net/v1",
        "apiKey": "{env:AIGW_VK_OPENCODE}"
      },
      "models": {
        "bedrock/claude-opus": { "name": "Claude Opus (Bedrock)" },
        "bedrock/claude-sonnet": { "name": "Claude Sonnet (Bedrock)" },
        "bedrock/claude-haiku": { "name": "Claude Haiku (Bedrock)" },
        "vertex/gemini-pro": { "name": "Gemini Pro (Vertex)" },
        "vertex/gemini-flash": { "name": "Gemini Flash (Vertex)" }
      }
    }
  }
}
```

Check: `opencode run "say pong"`.

## Escape hatch

OpenCode can talk to Bedrock directly with your own AWS login: `aws login`, then pick an `amazon-bedrock/…` model in OpenCode. Usage then isn't tracked or capped by the gateway.
