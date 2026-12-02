# Context & Glossary

Living glossary for the homelab AI gateway project. Terms are added as the design is settled; decisions live in `docs/adr/`.

## Goal

Run a self-hosted **AI Gateway** (Bifrost) on the local network so that coding **Clients** share one endpoint for LLM providers. Installation, configuration and versions are managed as code, and the same process is reused for other services on the same **Proxmox Host**.

## Terms

| Term | Meaning |
|---|---|
| **AI Gateway** | The Bifrost instance: one OpenAI/Anthropic-compatible HTTP endpoint on the LAN that routes requests to upstream LLM **Providers**. |
| **Provider** | An upstream LLM API that the gateway forwards to (e.g. Anthropic, OpenAI, a local model server). |
| **Client** | Any tool that sends LLM requests through the gateway: Claude Code, OpenCode, Aider, and standalone agents/harnesses. |
| **Proxmox Host** | The single physical Proxmox server on the LAN. Managed by hand except where automating it is trivial. |
| **Service VM** | A Debian/Ubuntu VM cloned from a **Template** that runs one or more services, configured from this repo. |
| **Template** | A pre-built Proxmox VM template (cloud-init enabled) that Service VMs are cloned from. |

## Open questions

- _(tracked during the grilling session)_
