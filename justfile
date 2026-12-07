# Common commands. Tool versions come from mise.toml.

set shell := ["bash", "-euo", "pipefail", "-c"]

secrets := "secrets"

default:
    @just --list

# Run an OpenTofu command in a stack with secrets loaded, e.g. `just tofu proxmox plan`
tofu stack *args:
    scripts/with-secrets.sh {{secrets}}/tofu.yaml {{secrets}}/{{stack}}.yaml -- tofu -chdir=tofu/{{stack}} {{args}}

init stack: (tofu stack "init")

plan stack: (tofu stack "plan")

apply stack: (tofu stack "apply")

# Copy cloud credentials (tofu outputs) into SOPS for Ansible
sync-gateway-secrets:
    scripts/sync-gateway-secrets.sh

# Install Ansible collections
galaxy:
    cd ansible && ansible-galaxy collection install -r requirements.yml

# Configure Service VMs with Ansible, e.g. `just deploy gateway`
deploy target="site":
    cd ansible && ansible-playbook playbooks/{{target}}.yml

# Formatting and lint checks (same as CI)
check:
    tofu fmt -check -recursive tofu
    for d in tofu/*/; do tofu -chdir="$d" init -backend=false -input=false >/dev/null && tofu -chdir="$d" validate; done
    cd ansible && ansible-lint
    ./scripts/check-secrets-encrypted.sh

fmt:
    tofu fmt -recursive tofu

# Bedrock model access: `just bedrock status|request anthropic.claude-haiku-5-5 ...` (see scripts/bedrock-access.sh)
bedrock cmd +models:
    scripts/bedrock-access.sh {{cmd}} {{models}}

# Smoke-test the live gateway (TLS, auth, every Model Alias, Virtual Key scoping, passthrough)
smoke *args:
    pytest -p no:cacheprovider tests/smoke {{args}}

# Print one Client's Virtual Key, e.g. `just client-show opencode` (see clients/)
client-show client:
    @sops decrypt --extract '["virtual_keys"]["{{client}}"]' {{secrets}}/gateway.yaml

# Create a Virtual Key for a new Client with access to all models, e.g. `just client-add my-agent 20`
client-add client budget="30":
    scripts/client-add.sh {{client}} {{budget}}

# Remove a Client's Virtual Key and its gateway config entry, e.g. `just client-remove my-agent`
client-remove client:
    scripts/client-remove.sh {{client}}
