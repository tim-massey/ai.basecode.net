# Cloud bootstrap (manual, once)

The cloud stack (`tofu/cloud`) runs with your own short-lived admin credentials. Its outputs (the gateway's Bedrock key and Vertex service-account key) and the hand-made Cloudflare DNS token are the only long-lived credentials, and they all live in SOPS.

## 1. Log in

```bash
aws login                                  # IAM user via browser; use `aws sso login --profile …` only if you use IAM Identity Center
aws sts get-caller-identity                # confirm who you are
gcloud auth application-default login
```

If OpenTofu can't find AWS credentials from an `aws login` session, export them for the run:
`eval "$(aws configure export-credentials --format env)" && just plan cloud`

Your Google account (the one `application-default login` used) needs:
- on the organization: Project Creator and **Organization Policy Administrator** (for the project-scoped service-account-key exception)
- on the billing account itself: **Billing Account User** (`roles/billing.user`). Without it, apply fails with `missing permission ... billing.resourceAssociations.create`. Check with `gcloud billing accounts get-iam-policy <id>`.

AWS: each Bedrock model needs two things before the gateway's IAM user (which deliberately lacks Marketplace permissions) can call it:

- its **Marketplace agreement** accepted by an admin;
- **inference quotas** above 0. New Claude models start at 0 tokens per minute and need a quota increase, which AWS Support reviews (hours to days; a closed case is not an approval).

After `just apply cloud`, and whenever a Model Alias moves to a new model:

```bash
just bedrock request anthropic.claude-haiku-5-5 anthropic.claude-sonnet-5-5 anthropic.claude-opus-5-5
just bedrock status  anthropic.claude-haiku-5-5 anthropic.claude-sonnet-5-5 anthropic.claude-opus-5-5
```

Use base model ids (no `global.` prefix). The script (`scripts/bedrock-access.sh`) is safe to rerun. It uses `AWS_PROFILE` (default `root`) and ignores `AWS_BEARER_TOKEN_BEDROCK`, which would otherwise override the profile. `BEDROCK_TPM`, `BEDROCK_RPM` and `BEDROCK_SCOPE` (`global`, `geo`, `both`) change what it asks for. A model is ready when `status` shows `AVAILABLE` and a `Global …` tokens-per-minute value above 0.

If the account's value is below the AWS default (often 0 on a new account while the default is millions), Service Quotas rejects any request at or below the default. `request` then prints the text for a manual Support Center case (Service limit increase > Amazon Bedrock) instead.

## 2. Cloudflare DNS token

In the Cloudflare dashboard → My Profile → API Tokens → Create Token → **Edit zone DNS** template:
- Permissions: Zone → DNS → Edit, and add Zone → Zone → Read
- Zone Resources: Include → Specific zone → `basecode.net`

This one token is used by OpenTofu (for the `aigw` record) and by Caddy (for its certificate's DNS-01 challenge). It deliberately can't create other tokens: a token that can mint tokens is an admin credential.

## 3. Store the inputs

```bash
sops secrets/cloud.yaml
```

```yaml
TF_VAR_aws_profile: default             # or leave out
TF_VAR_budget_alert_email: <you@example.com>
TF_VAR_gcp_project_id: aigw-<something-unique>
TF_VAR_gcp_org_id: "<numeric org id>"        # gcloud organizations list
TF_VAR_gcp_billing_account: <XXXXXX-XXXXXX-XXXXXX>  # gcloud billing accounts list
TF_VAR_cloudflare_api_token: <DNS token from step 2>
TF_VAR_gateway_ip: <gateway static IP>
```

## 4. Apply and hand the credentials to Ansible

```bash
just init cloud
just apply cloud          # if the SA key fails on a policy error, wait 2 minutes and apply again
just sync-gateway-secrets
```

## 5. AI Studio key (free tier)

In a separate Google Cloud project **with no billing**, create a key at aistudio.google.com, then:

```bash
sops secrets/gateway.yaml   # replace ai_studio_api_key
```

## 6. OpenAI key (pay-per-token)

Create a project API key at platform.openai.com (set a monthly limit on the project), then:

```bash
sops secrets/gateway.yaml   # set openai_api_key
```

It goes in `gateway.yaml`, not `gateway-cloud.yaml`: `just sync-gateway-secrets` rewrites that file from OpenTofu outputs.

## 7. ElevenLabs key (speech, sound effects and music)

Create an API key at elevenlabs.io (Developers → API Keys) for the gateway only. Allow just Text to Speech, Sound Effects and Music Generation, and set a credit limit on it. Then:

```bash
sops secrets/gateway.yaml   # set elevenlabs_api_key
```

Like the OpenAI key, it goes in `gateway.yaml`. Only the `sensory-quest` Client may use it (see `clients/sensory-quest.md`).

## Rotation

- Bedrock / Vertex: `just tofu cloud apply -replace=aws_iam_access_key.bifrost` (or `google_service_account_key.bifrost`), then `just sync-gateway-secrets` and `just deploy gateway`.
- Cloudflare: roll the token in the dashboard (API Tokens → Roll), update `TF_VAR_cloudflare_api_token` with `sops edit secrets/cloud.yaml`, then `just sync-gateway-secrets` and `just deploy gateway`.
- OpenAI: create a new key, replace `openai_api_key` with `sops secrets/gateway.yaml`, `just deploy gateway`, then revoke the old key.
- ElevenLabs: the same as OpenAI, with `elevenlabs_api_key`.
- A Virtual Key: change its value in `secrets/gateway.yaml`, `just deploy gateway`, update that Client.
