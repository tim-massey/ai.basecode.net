#!/usr/bin/env bash
# Usage: with-secrets.sh <secrets file>... -- <command>...
# Exports the keys of each existing SOPS file as env vars, then runs the command.
set -euo pipefail
files=()
while [[ $# -gt 0 && $1 != "--" ]]; do files+=("$1"); shift; done
shift
for f in "${files[@]}"; do
  [[ -f $f ]] || continue
  while IFS= read -r line; do
    export "${line?}"
  done < <(sops decrypt --output-type dotenv "$f")
done
exec "$@"
