# Antigravity CLI (`agy`)

Gemini on the free-tier AI Studio key through the gateway's Gemini API route, on the `agy` Virtual Key.

> `agy`'s gateway mode is undocumented: the settings below were found in the `agy` 1.5.18 binary and tested against this gateway. An `agy` update may change or remove them.
>
> Tested: `vertex/gemini-flash` works through `/genai`. Claude models through `agy` fail (Bifrost can't translate `agy`'s request), which doesn't matter here: the `agy` key only allows Gemini. The free-tier Gemini route needs the real AI Studio key first.

## Setup

Shell profile:

```bash
export AGY_LLM_GATEWAY_URL=https://aigw.basecode.net/genai
export AGY_LLM_GATEWAY_API_KEY=<agy Virtual Key>
export AGY_LLM_GATEWAY_MODELS=gemini/<model>     # comma-separated; what /model offers
```

`agy` speaks the Gemini API (`/v1beta/models/<model>:streamGenerateContent`), so the URL is the gateway's `/genai` route, not `/v1`. Then `agy --model gemini/<model>`.

## Escape hatch

```bash
env -u AGY_LLM_GATEWAY_URL -u AGY_LLM_GATEWAY_API_KEY -u AGY_LLM_GATEWAY_MODELS agy
```

That runs `agy` on your own Google login, without the gateway.
