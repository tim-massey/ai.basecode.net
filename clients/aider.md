# Aider

Pay-per-token Claude (Bedrock) and Gemini (Vertex) through the gateway's OpenAI-compatible route, on the `aider` Virtual Key.

## Setup

Shell profile:

```bash
export OPENAI_API_BASE=https://aigw.basecode.net/v1
export OPENAI_API_KEY=<aider Virtual Key>
```

`~/.aider.conf.yml`:

```yaml
model: openai/bedrock/claude-sonnet
weak-model: openai/bedrock/claude-haiku
```

The `openai/` prefix tells Aider to use the OpenAI-compatible API; it strips it and sends `bedrock/claude-sonnet` to the gateway. Aider warns that it doesn't know these models' context windows or prices; that's harmless (the gateway tracks cost), or silence it with `--no-show-model-warnings`.

Check: `aider --message "say pong" --no-git`.

## Escape hatch

Unset the two variables and use Bedrock directly with your own AWS login (`aws login`, then `--model bedrock/global.anthropic.claude-sonnet-4-6`). Usage then isn't tracked or capped by the gateway.
