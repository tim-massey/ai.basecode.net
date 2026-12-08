# Context & Glossary

Living glossary for the homelab AI gateway project. Terms are added as the design is settled; decisions live in `docs/adr/`.

## Goal

Run a self-hosted **AI Gateway** (Bifrost) on the local network so that coding **Clients** share one endpoint for LLM providers. Installation, configuration and versions are managed as code, and the same process is reused for other services on the same **Proxmox Host**.

## Terms

| Term | Meaning |
|---|---|
| **AI Gateway** | The Bifrost instance: one OpenAI/Anthropic-compatible HTTP endpoint on the LAN that routes requests to upstream LLM **Providers**. |
| **Provider** | An upstream LLM API that the gateway forwards to (e.g. Anthropic, AWS Bedrock, GCP Vertex AI, the Gemini API, OpenAI, ElevenLabs, a local model server). |
| **Client** | One tool that sends LLM requests through the gateway, regardless of which machine it runs on: Claude Code, OpenCode, Aider, gemini-cli, the Antigravity CLI, or a single standalone agent. _Avoid_: user, machine. |
| **Proxmox Host** | The single physical Proxmox server on the LAN. Managed by hand except where automating it is trivial. |
| **Service VM** | A Debian VM cloned from a **Template** that runs exactly one service, together with the containers that exist only to support it (e.g. the gateway VM runs Bifrost plus the Caddy proxy that terminates TLS for it). Configured from this repo. |
| **Virtual Key** | A credential the gateway issues to one **Client**. It identifies that Client for usage tracking and limits, and never exposes the real **Provider** credentials. |
| **Model Alias** | A stable model name owned by the gateway (e.g. `claude-sonnet`, `gemini-pro`) that Clients request. The gateway maps it to a concrete model at one **Provider**. _Avoid_: model ID, deployment. |
| **Provider Key** | A pay-per-token credential for a **Provider** that only the gateway holds (e.g. a Bedrock IAM key or a Vertex service account). |
| **Subscription** | A flat-rate account login owned by a person (e.g. Claude Max, Google AI Pro), as opposed to a **Provider Key**. |
| **Subscription Passthrough** | The gateway forwarding a **Client**'s own **Subscription** credential to the Provider, while still applying that Client's **Virtual Key** for tracking and limits. |
| **Template** | A pre-built Proxmox VM template (cloud-init enabled) that Service VMs are cloned from. |

## Open questions

- _(none currently)_
