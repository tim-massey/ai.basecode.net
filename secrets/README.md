# Secrets

SOPS-encrypted YAML, one file per concern. Edit with `sops secrets/<file>.yaml`.

| File | Holds | Created by |
|---|---|---|
| `tofu.yaml` | `TF_VAR_state_passphrase` for OpenTofu state encryption | slice 1 (manual) |
| `proxmox.yaml` | `TF_VAR_*` inputs for the Proxmox stack (API token) | slice 2 (manual) |
| `cloud.yaml` | `TF_VAR_*` inputs for the cloud stack (Cloudflare bootstrap token) | slice 4 (manual) |
| `gateway.yaml` | Provider Keys, Virtual Keys, AI Studio key | slices 4–6 |

Keys are exported as environment variables by `scripts/with-secrets.sh` (used by `just tofu`), so name OpenTofu inputs `TF_VAR_*`.
