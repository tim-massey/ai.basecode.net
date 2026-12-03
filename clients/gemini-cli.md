# gemini-cli

Gemini on the free-tier AI Studio key through the gateway's Gemini API route, on the `gemini-cli` Virtual Key. Free-tier prompts may be used by Google to improve its products.

> Not yet verified end to end: needs the real AI Studio key in `secrets/gateway.yaml`. `just smoke` checks it once the key is set.

## Setup

`~/.gemini/.env`:

```bash
GEMINI_API_KEY=<gemini-cli Virtual Key>
GOOGLE_GEMINI_BASE_URL=https://aigw.basecode.net/genai
```

In gemini-cli choose **Use Gemini API Key** (not "Login with Google" or Vertex AI). gemini-cli reads the first `.env` it finds walking up from the current directory, so a project `.env` can override this one.

Models need the provider prefix: `gemini --model gemini/<model>`, e.g. one listed by `GET https://aigw.basecode.net/v1/models` with this key.

## Escape hatch

Remove the two lines from `~/.gemini/.env` and choose **Login with Google**: gemini-cli's own free tier, without the gateway.
