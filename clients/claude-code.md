# Claude Code

Uses your Claude **Subscription** through the gateway (**Subscription Passthrough**, ADR 0002). The gateway records usage against the `claude-code` Virtual Key; your subscription limits still apply.

## Setup

Add to your shell profile (`~/.zshrc`) on each machine:

```bash
export ANTHROPIC_BASE_URL=https://aigw.basecode.net/anthropic
export ANTHROPIC_CUSTOM_HEADERS="x-bf-vk: <claude-code Virtual Key>"
```

Sign in with your subscription as usual (`/login`). Do **not** set `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` or `apiKeyHelper`: any of them replaces the subscription login. Leave `CLAUDE_CODE_USE_BEDROCK` / `CLAUDE_CODE_USE_VERTEX` unset; they bypass the gateway.

Check: `claude -p "say pong"`, then find the request under the `claude-code` key in the gateway UI.

## Pay-per-token models

The same key can use the Bedrock Model Aliases, e.g. when the subscription limit is hit:

```bash
claude --model bedrock/claude-sonnet
```

Claude Code warns that it doesn't know the context window of `bedrock/*` names and assumes 1M tokens. See [model config](https://code.claude.com/docs/en/model-config#correct-the-window-for-a-gateway-or-custom-model-id) to set it.

## Escape hatch

Run Claude Code directly against Anthropic, still on your subscription:

```bash
env -u ANTHROPIC_BASE_URL -u ANTHROPIC_CUSTOM_HEADERS claude
```
