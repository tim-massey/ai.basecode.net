#!/usr/bin/env bash
# Copy the cloud stack's credential outputs into secrets/gateway-cloud.yaml
# (SOPS-encrypted) for Ansible. Plaintext never touches the disk.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/with-secrets.sh secrets/tofu.yaml secrets/cloud.yaml -- \
  tofu -chdir=tofu/cloud output -json \
  | python3 -I -c '
import json, sys
outs = json.load(sys.stdin)
keys = ["gateway_fqdn", "bedrock_region", "bedrock_access_key_id", "bedrock_secret_access_key",
        "vertex_project_id", "vertex_credentials_b64", "cloudflare_dns01_token"]
print(json.dumps({k: outs[k]["value"] for k in keys}))
' \
  | sops encrypt --filename-override secrets/gateway-cloud.yaml \
      --input-type json --output-type yaml /dev/stdin > secrets/gateway-cloud.yaml.new
mv secrets/gateway-cloud.yaml.new secrets/gateway-cloud.yaml
echo "Updated secrets/gateway-cloud.yaml"
