#!/usr/bin/env bash
# Create a Virtual Key for a new Client.
#   1. Generates a random key and stores it in secrets/gateway.yaml under
#      virtual_keys.<name> (SOPS-encrypted; the plaintext never touches the disk).
#   2. Appends the Client to gateway_clients in the Bifrost config with no
#      `providers`, so it may use every model (gateway_default_providers).
# Apply it with `just deploy gateway`.
set -euo pipefail
cd "$(dirname "$0")/.."

name="${1:?usage: client-add.sh <client-name> [budget_usd]}"
budget="${2:-30}"
secrets=secrets/gateway.yaml
config=ansible/inventory/group_vars/gateway/bifrost.yml

if [[ ! "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
  echo "Client name must be lowercase letters, digits and single dashes: $name" >&2
  exit 1
fi
if [[ ! "$budget" =~ ^[0-9]+$ ]]; then
  echo "Budget must be a whole number of USD: $budget" >&2
  exit 1
fi
if sops decrypt --extract "[\"virtual_keys\"][\"$name\"]" "$secrets" >/dev/null 2>&1; then
  echo "A Virtual Key for '$name' already exists in $secrets" >&2
  exit 1
fi
if grep -qE "^  - name: ${name}\$" "$config"; then
  echo "'$name' is already in gateway_clients in $config" >&2
  exit 1
fi

# Value goes in on stdin (as a JSON string) so it never appears in argv.
printf '"sk-bf-%s"' "$(openssl rand -hex 24)" \
  | sops set --value-stdin "$secrets" "[\"virtual_keys\"][\"$name\"]"

# Append to the end of the gateway_clients list (just before bifrost_config).
python3 -I - "$config" "$name" "$budget" <<'EOF'
import sys
path, name, budget = sys.argv[1:]
text = open(path).read()
marker = "\nbifrost_config:"
head, sep, tail = text.partition(marker)
if not sep:
    sys.exit(f"Could not find 'bifrost_config:' in {path}")
entry = f"  - name: {name}\n    budget_usd: {budget}\n    # No providers: every model (gateway_default_providers).\n"
open(path, "w").write(head.rstrip("\n") + "\n" + entry + sep + tail)
EOF

echo "Created Virtual Key '$name' (budget \$$budget/month, all models)."
echo "Next: review the diff, commit, then \`just deploy gateway\`. Print it with \`just client-show $name\`."
