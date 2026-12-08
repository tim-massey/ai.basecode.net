# Build checklist

Vertical slices for the v1 **AI Gateway**, in order. Terms are as defined in `GLOSSARY.md`; decisions are in `docs/adr/`.

## 1. Repo scaffolding
- [x] `mise.toml` pinning OpenTofu, Ansible, SOPS and age
- [x] `justfile` with `plan`, `apply` and `deploy` recipes
- [x] age key generated; `.sops.yaml` creation rules
- [x] Layout: `tofu/proxmox/`, `tofu/cloud/`, `ansible/`, `secrets/` (`clients/` arrives in slice 6)
- [x] OpenTofu state encryption configured; state gitignored and backed up with the workstation
- [x] GitHub Actions: `tofu fmt`/`validate`, `ansible-lint`, a check that no secret is in plaintext
- [x] Renovate config covering image tags, OpenTofu providers, Ansible collections and mise tools

## 2. Proxmox access and Template
_Code written and validated, not yet applied._
- [ ] Manual (`docs/runbooks/proxmox-bootstrap.md`): dedicated Proxmox user, a role scoped to VM and storage operations, an API token stored in SOPS
- [x] `tofu/proxmox`: download the Debian 13 cloud image and create the cloud-init **Template**

## 3. Gateway Service VM
_Code written and validated, not yet applied. Needs the gateway's static IP._
- [x] Clone the gateway **Service VM** from the Template with a static IP, your SSH key and qemu-guest-agent via cloud-init
- [x] A separate data disk for Bifrost state (the only part that gets backed up)
- [x] Ansible base role: Docker, nftables (443 from the LAN, SSH from the workstation)

## 4. Cloud stack (`tofu/cloud`)
_Code written and validated, not yet applied. See `docs/runbooks/cloud-bootstrap.md`._
- [x] AWS: IAM user allowed only to invoke Bedrock models (`ap-southeast-2`, `global.` profiles), its access key, and a US$100/month budget alert
- [x] GCP: new `aigw` project; project-scoped override of the SA-key-creation policies; service account with `roles/aiplatform.user` and its key; a US$50/month budget alert
- [x] Cloudflare: `ai.basecode.net` A record pointing at the VM's IP (managed by OpenTofu)
- [ ] Manual, documented: zone-scoped DNS token (shared by OpenTofu and Caddy)
- [ ] Manual, documented: free-tier AI Studio key in a separate project with no billing, stored in SOPS

## 5. Bifrost and Caddy deployment
_Code written and linted, not yet deployed. config.json follows Bifrost's docs but hasn't been run through Bifrost itself._
- [x] Caddy image with the Cloudflare DNS plugin, pinned
- [x] Compose project: Caddy on 443 with `network_mode: host` (so the nftables LAN-only rule applies; Docker-published ports bypass it), Bifrost on localhost only, image tags pinned
- [x] `config.json` rendered by Ansible, with `source_of_truth: "config.json"` (ADR 0001) and secrets referenced as `env.*`
- [x] Providers: Anthropic (passthrough only), Bedrock, Vertex (`global`), Gemini (AI Studio), OpenAI (pay-per-token), ElevenLabs (speech and sound effects, sensory-quest only)
- [x] SQLite logs store on the data disk, `retention_days: 90`

## 6. Virtual Keys, Model Aliases and Clients
- [x] Model Aliases: `claude-opus`, `claude-sonnet`, `claude-haiku` → Bedrock `global.` 5.5 (temporarily Opus 4.6 / Sonnet 4.6 / Haiku 4.5 until the 5.5 quota increase is approved); `gemini-pro` → Vertex `gemini-4-carbon`; `gemini-flash` → Vertex `gemini-4-hydrogen`
- [x] `enforce_auth_on_inference: true`
- [x] One Virtual Key per Client, each with a monthly budget (values generated in `secrets/gateway.yaml`):
  - [x] `claude-code`: all aliases plus Subscription Passthrough (ADR 0002)
  - [x] `opencode`, `aider`, and one per agent: all aliases
  - [x] `gemini-cli`, `agy`: Gemini (AI Studio) Provider only, all models
- [x] `clients/`: setup for each Client (env vars, which aliases to use) and the gateway-down escape hatch; `just client-show <client>`
  - [x] Verified: Claude Code (passthrough and `bedrock/*`), the `/v1` Bearer route (OpenCode, Aider), `agy` gateway mode on `/genai`
  - [ ] Verify gemini-cli and `agy` on the free tier once the AI Studio key is set; install and try OpenCode and Aider

## 7. Operations
- [ ] Backup of the data disk (vzdump of that disk only)
- [ ] Runbook: rebuilding (key rotation is in `docs/runbooks/cloud-bootstrap.md`) the VM, rotating keys (AWS, GCP SA, AI Studio, Cloudflare, Virtual Keys), bumping a Model Alias

## Deferred
Local models, a Cloudflare Tunnel for external access, subscription-sharing proxies, high availability and uptime monitoring.
