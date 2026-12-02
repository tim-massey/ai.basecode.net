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

AWS: Bedrock models are enabled per account on first use, but only when that first call comes from someone with AWS Marketplace permissions. The gateway's IAM user deliberately lacks them, so after `just apply cloud`, call each model once as your admin user (needs a payment method on the account; can take up to 15 minutes):

```bash
for m in haiku sonnet opus; do aws bedrock-runtime converse --region ap-southeast-2 \
  --model-id global.anthropic.claude-$m-5-5 \
  --messages '[{"role":"user","content":[{"text":"hi"}]}]' \
  --inference-config maxTokens=8 --query 'output.message.content[0].text' --output text; done
```

Bumping a Model Alias to a new model needs the same one-off call for that model.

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

## Rotation

- Bedrock / Vertex: `just tofu cloud apply -replace=aws_iam_access_key.bifrost` (or `google_service_account_key.bifrost`), then `just sync-gateway-secrets` and `just deploy gateway`.
- Cloudflare: roll the token in the dashboard (API Tokens → Roll), update `TF_VAR_cloudflare_api_token` with `sops edit secrets/cloud.yaml`, then `just sync-gateway-secrets` and `just deploy gateway`.
- A Virtual Key: change its value in `secrets/gateway.yaml`, `just deploy gateway`, update that Client.
