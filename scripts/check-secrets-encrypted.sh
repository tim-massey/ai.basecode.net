#!/usr/bin/env bash
# Fail if any file under secrets/ (other than README.md) is not SOPS-encrypted.
set -euo pipefail
status=0
while IFS= read -r -d '' f; do
  if ! grep -q '^sops:' "$f"; then
    echo "NOT ENCRYPTED: $f" >&2
    status=1
  fi
done < <(find secrets -type f ! -name README.md -print0)
exit $status
