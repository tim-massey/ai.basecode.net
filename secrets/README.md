# Secrets

SOPS-encrypted YAML, one file per concern. Edit with `sops secrets/<file>.yaml`.

| File | Holds | Created by |
|---|---|---|
| `tofu.yaml` | `TF_VAR_state_passphrase` for OpenTofu state encryption | slice 1 (manual) |
| `proxmox.yaml` | `TF_VAR_*` inputs for the Proxmox stack (API token) | slice 2 (manual) |
| `cloud.yaml` | `TF_VAR_*` inputs for the cloud stack (including the hand-made Cloudflare DNS token) | slice 4 (manual) |
| `gateway.yaml` | Virtual Keys, Bifrost admin password, AI Studio key, OpenAI key, ElevenLabs key | generated in slice 5; set the AI Studio, OpenAI and ElevenLabs keys by hand |
| `gateway-cloud.yaml` | Bedrock, Vertex and Cloudflare credentials | `just sync-gateway-secrets` from the cloud stack's outputs |

Keys are exported as environment variables by `scripts/with-secrets.sh` (used by `just tofu`), so name OpenTofu inputs `TF_VAR_*`.
