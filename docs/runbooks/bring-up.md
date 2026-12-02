# Bring-up: from nothing to a working gateway

The whole order, start to finish. Each step links to the runbook with the detail. Also use this to rebuild.

1. **Proxmox access**: [proxmox-bootstrap.md](proxmox-bootstrap.md) (API token, Import content on `local`, `secrets/proxmox.yaml`)
2. **Template and Service VM**
   ```bash
   just init proxmox && just apply proxmox
   ```
   Check: `ssh admin@<gateway IP>` works.
3. **Cloud stack**: [cloud-bootstrap.md](cloud-bootstrap.md) (log in, Cloudflare token, `secrets/cloud.yaml`)
   ```bash
   just init cloud && just apply cloud
   just sync-gateway-secrets
   ```
   Check: `dig +short aigw.basecode.net` returns the gateway IP.
4. **AI Studio key**: `sops edit secrets/gateway.yaml` and replace `ai_studio_api_key` (cloud-bootstrap.md step 5).
5. **Deploy the gateway**
   ```bash
   just galaxy                 # once, or after requirements.yml changes
   just deploy gateway
   ```
   Check: `curl -s -o /dev/null -w '%{http_code}\n' https://aigw.basecode.net/v1/chat/completions` returns 401 (TLS works, auth enforced).
6. **Smoke test**: `just smoke` (TLS, auth, every Model Alias, Virtual Key scoping, Subscription Passthrough). Then confirm the requests show in the Bifrost UI logs.
7. **Clients**: point each tool at the gateway (`clients/`, slice 6).

Re-run step 5 after any change to `ansible/` or `secrets/gateway*.yaml`.
