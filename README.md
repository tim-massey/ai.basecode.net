# aigw

A self-hosted **AI Gateway** for a homelab. One endpoint on the LAN, `https://ai.basecode.net`, fronts several LLM providers so every coding tool shares the same URL, per-tool credentials, budgets and usage logs. The gateway is [Bifrost](https://github.com/maximhq/bifrost) behind Caddy, running on a Proxmox VM. Infrastructure, configuration and secrets are all managed as code in this repo.

Terms such as **Client**, **Virtual Key**, **Model Alias** and **Subscription Passthrough** are defined in [GLOSSARY.md](GLOSSARY.md).

## Architecture

```mermaid
C4Context
    title aigw: system context

    Person(user, "Developer", "Runs coding tools on LAN machines")

    System_Boundary(clients, "Clients (LAN)") {
        System(cc, "Claude Code", "Subscription Passthrough, plus Bedrock")
        System(oc, "OpenCode / Aider", "OpenAI-compatible /v1")
        System(gem, "gemini-cli / agy", "Gemini API /genai")
    }

    System(desktop, "Claude Desktop", "Not a Client: bypasses the gateway, own Claude login")

    System_Boundary(home, "Proxmox Host (LAN)") {
        System(gw, "AI Gateway", "Bifrost + Caddy (TLS) on one Service VM. Virtual Keys, Model Aliases, budgets, logs")
        System_Ext(local, "Local models", "Planned, not deployed")
    }

    Enterprise_Boundary(providers, "Provider APIs (internet)") {
        System_Ext(anthropic, "Anthropic API", "Claude Subscription, passthrough only")
        System_Ext(bedrock, "AWS Bedrock", "Claude via global. profiles, ap-southeast-2")
        System_Ext(vertex, "Google Vertex AI", "Gemini, pay-per-token")
        System_Ext(studio, "Gemini API (AI Studio)", "Free-tier key, no billing")
        System_Ext(openai, "OpenAI API", "GPT and embeddings, pay-per-token")
        System_Ext(elevenlabs, "ElevenLabs API", "Speech and sound effects, pay-per-use")
    }

    Rel(user, cc, "Uses")
    Rel(user, oc, "Uses")
    Rel(user, gem, "Uses")
    Rel(user, desktop, "Uses")

    Rel(cc, gw, "HTTPS /anthropic", "Virtual Key + own login token")
    Rel(oc, gw, "HTTPS /v1", "Virtual Key")
    Rel(gem, gw, "HTTPS /genai", "Virtual Key")
    Rel(desktop, anthropic, "HTTPS direct", "Own Subscription login")

    Rel(gw, bedrock, "InvokeModel", "IAM Provider Key")
    Rel(gw, vertex, "generateContent", "Service account Provider Key")
    Rel(gw, studio, "generateContent", "AI Studio Provider Key")
    Rel(gw, anthropic, "Forwards Client's own token", "Passthrough")
    Rel(gw, openai, "Chat, embeddings", "OpenAI Provider Key")
    Rel(gw, elevenlabs, "Text-to-speech, sound generation", "ElevenLabs Provider Key")
    Rel(gw, local, "OpenAI-compatible", "Deferred")

    UpdateRelStyle(gw, local, $lineColor="grey", $textColor="grey")
    UpdateElementStyle(local, $bgColor="white", $fontColor="grey", $borderColor="grey")
    UpdateRelStyle(desktop, anthropic, $lineColor="grey", $textColor="grey")
    UpdateLayoutConfig($c4ShapeInRow="3", $c4BoundaryInRow="1")
```

Clients only ever hold a Virtual Key. Real Provider credentials exist only on the gateway VM. The gateway only accepts connections from the LAN.

## Layout

| Path | Contents |
|---|---|
| `tofu/proxmox/` | Debian cloud-init Template and the gateway Service VM |
| `tofu/cloud/` | AWS IAM and budget, GCP project and service account, Cloudflare DNS |
| `ansible/` | Roles `base` (Docker, nftables) and `gateway` (Bifrost `config.json`, Caddy, compose) |
| `secrets/` | SOPS and age encrypted credentials; never plaintext |
| `clients/` | Setup instructions and escape hatch for each Client |
| `tests/smoke/` | Smoke tests against the live gateway |
| `docs/` | [Checklist](docs/checklist.md), [runbooks](docs/runbooks/), [ADRs](docs/adr/) |
| `scripts/` | Helpers used by the `justfile` |

## Getting started

Tool versions are pinned in `mise.toml`:

```bash
mise install
just --list
```

Bring-up order is in [docs/runbooks/bring-up.md](docs/runbooks/bring-up.md): Proxmox bootstrap, cloud bootstrap, `just apply`, then `just deploy gateway`.

## Common commands

| Command | What it does |
|---|---|
| `just plan <stack>` / `just apply <stack>` | OpenTofu for `proxmox` or `cloud` |
| `just deploy gateway` | Configure the gateway VM with Ansible |
| `just smoke` | Test TLS, auth, every Model Alias, Virtual Key scoping and passthrough |
| `just client-show <client>` | Print a Client's Virtual Key |
| `just client-add <name> [budget]` | Create a Virtual Key for a new Client (all models, default $30/month) and add it to the gateway config |
| `just client-remove <name>` | Remove a Client's Virtual Key and its gateway config entry |
| `just bedrock status\|request ...` | Bedrock model agreements and quotas |
| `just check` | Format and lint checks (same as CI) |

## Using the gateway

Point a tool at `https://ai.basecode.net` with its Virtual Key. Model names are `<provider>/<Model Alias>`, such as `bedrock/claude-sonnet` or `vertex/gemini-pro`. Per-tool instructions are in [clients/](clients/README.md).

## Design decisions

- [ADR 0001](docs/adr/0001-bifrost-config-json-is-source-of-truth.md): `config.json` is the only source of truth; the Bifrost UI is read-only in practice.
- [ADR 0002](docs/adr/0002-subscriptions-pass-through-only.md): Subscriptions are passed through, never stored or shared.

## Status

Work is tracked as vertical slices in [docs/checklist.md](docs/checklist.md). Local models, external access via a Cloudflare Tunnel and high availability are deferred.
