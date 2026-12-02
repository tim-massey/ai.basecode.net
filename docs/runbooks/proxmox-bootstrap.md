# Proxmox bootstrap (manual, once)

OpenTofu talks to Proxmox as a dedicated user with a scoped API token. This is the only step done by hand on the **Proxmox Host**. Run it in a root shell on the host.

```bash
# 1. Role with only the privileges OpenTofu needs
pveum role add OpenTofu -privs "Datastore.Allocate Datastore.AllocateSpace Datastore.AllocateTemplate Datastore.Audit Pool.Allocate Sys.Audit Sys.Console Sys.Modify SDN.Use VM.Allocate VM.Audit VM.Clone VM.Config.CDROM VM.Config.Cloudinit VM.Config.CPU VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.Migrate VM.PowerMgmt VM.GuestAgent.Audit"

# 2. User, bound to the role at the root path
pveum user add tofu@pve --comment "OpenTofu (aigw repo)"
pveum aclmod / -user tofu@pve -role OpenTofu

# 3. Token (privilege separation off, so it inherits the user's role). Prints the secret once.
pveum user token add tofu@pve aigw --privsep 0
```

If step 1 rejects a privilege name, your Proxmox version predates or postdates it: drop `VM.GuestAgent.Audit` on Proxmox 8 (add `VM.Monitor` instead).

The `image_datastore_id` storage (default `local`) must allow the **Import** content type: Datacenter → Storage → local → Content.

## Store the token

```bash
sops secrets/proxmox.yaml
```

```yaml
TF_VAR_proxmox_endpoint: https://<proxmox-host>:8006/
TF_VAR_proxmox_api_token: tofu@pve!aigw=<secret>
TF_VAR_node_name: <node name>
```

Then:

```bash
just init proxmox
just plan proxmox
just apply proxmox
```
