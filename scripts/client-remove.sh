#!/usr/bin/env bash
# Remove a Client's Virtual Key (the opposite of client-add.sh).
#   1. Deletes virtual_keys.<name> from secrets/gateway.yaml.
#   2. Removes the Client's entry from gateway_clients in the Bifrost config.
# Apply it with `just deploy gateway`; until then the key still works.
set -euo pipefail
cd "$(dirname "$0")/.."

name="${1:?usage: client-remove.sh <client-name>}"
secrets=secrets/gateway.yaml
config=ansible/inventory/group_vars/gateway/bifrost.yml

in_secrets=false
in_config=false
if sops decrypt --extract "[\"virtual_keys\"][\"$name\"]" "$secrets" >/dev/null 2>&1; then
  in_secrets=true
fi
if grep -qE "^  - name: ${name}\$" "$config"; then
  in_config=true
fi
if ! $in_secrets && ! $in_config; then
  echo "No Client '$name' in $secrets or $config" >&2
  exit 1
fi

if $in_secrets; then
  sops unset "$secrets" "[\"virtual_keys\"][\"$name\"]"
  echo "Removed virtual_keys.$name from $secrets"
fi

if $in_config; then
  # Drop the "  - name: <name>" line and its indented body, up to the next
  # list item, comment at list level, blank line or top-level key.
  python3 -I - "$config" "$name" <<'EOF'
import re, sys
path, name = sys.argv[1:]
lines = open(path).read().splitlines(keepends=True)
start = lines.index(f"  - name: {name}\n")
end = start + 1
while end < len(lines) and re.match(r"^ {4,}\S", lines[end]):
    end += 1
del lines[start:end]
open(path, "w").write("".join(lines))
EOF
  echo "Removed '$name' from gateway_clients in $config"
fi

echo "Next: review the diff, commit, then \`just deploy gateway\`."
