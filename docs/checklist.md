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
- [ ] AWS: IAM user allowed only to invoke Bedrock models (`ap-southeast-2`, `global.` profiles), its access key, and a US$100/month budget alert
- [ ] GCP: new `aigw` project; project-scoped override of the SA-key-creation policies; service account with `roles/aiplatform.user` and its key; a US$50/month budget alert
- [ ] Cloudflare: `aigw.basecode.net` A record pointing at the VM's IP; a DNS-edit token scoped to the zone, for Caddy
- [ ] Manual, documented: free-tier AI Studio key in a separate project with no billing, stored in SOPS

## 5. Bifrost and Caddy deployment
- [ ] Caddy image with the Cloudflare DNS plugin, pinned
- [ ] Compose project: Caddy on 443 with `network_mode: host` (so the nftables LAN-only rule applies; Docker-published ports bypass it), Bifrost on localhost only, image tags pinned
- [ ] `config.json` rendered by Ansible, with `source_of_truth: "config.json"` (ADR 0001) and secrets referenced as `env.*`
- [ ] Providers: Anthropic (passthrough only), Bedrock, Vertex (`global`), Gemini (AI Studio)
- [ ] SQLite logs store on the data disk, `retention_days: 90`

## 6. Virtual Keys, Model Aliases and Clients
- [ ] Model Aliases: `claude-opus`, `claude-sonnet`, `claude-haiku` → Bedrock `global.` 5.5; `gemini-pro` → Vertex `gemini-4-carbon`; `gemini-flash` → Vertex `gemini-4-hydrogen`
- [ ] `enforce_auth_on_inference: true`
- [ ] One Virtual Key per Client, each with a monthly budget:
  - [ ] `claude-code`: all aliases plus Subscription Passthrough (ADR 0002)
  - [ ] `opencode`, `aider`, and one per agent: all aliases
  - [ ] `gemini-cli`, `agy`: Gemini (AI Studio) Provider only, all models
- [ ] `clients/`: a setup snippet for each Client (env vars, which aliases to use) and the gateway-down escape hatch

## 7. Operations
- [ ] Backup of the data disk (vzdump of that disk only)
- [ ] Runbook: rebuilding the VM, rotating keys (AWS, GCP SA, AI Studio, Cloudflare, Virtual Keys), bumping a Model Alias

## Deferred
Local models, a Cloudflare Tunnel for external access, subscription-sharing proxies, high availability and uptime monitoring.
