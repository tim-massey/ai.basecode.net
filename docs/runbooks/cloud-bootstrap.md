# Cloud bootstrap (manual, once)

The cloud stack (`tofu/cloud`) runs with your own short-lived admin credentials. Only its outputs (the gateway's Bedrock key, Vertex service-account key and Cloudflare DNS token) are long-lived, and they go into SOPS.

## 1. Log in

```bash
aws sso login --profile <admin-profile>          # or any admin credentials
gcloud auth application-default login
```

Your Google account needs, at the organization level: Project Creator, Billing Account User, and **Organization Policy Administrator** (for the project-scoped service-account-key exception).

AWS: if this account has never used Anthropic models on Bedrock, submit the one-time Anthropic use-case form in the Bedrock console (Model catalog → any Claude model) first.

## 2. Cloudflare bootstrap token

In the Cloudflare dashboard → My Profile → API Tokens, create a token with:
- Zone → DNS → Edit, on `basecode.net`
- Zone → Zone → Read, on `basecode.net`
- User → API Tokens → Edit (lets OpenTofu create Caddy's narrower token)

## 3. Store the inputs

```bash
sops secrets/cloud.yaml
```

```yaml
TF_VAR_aws_profile: <admin-profile>
TF_VAR_budget_alert_email: <you@example.com>
TF_VAR_gcp_project_id: aigw-<something-unique>
TF_VAR_gcp_org_id: "<numeric org id>"        # gcloud organizations list
TF_VAR_gcp_billing_account: <XXXXXX-XXXXXX-XXXXXX>  # gcloud billing accounts list
TF_VAR_cloudflare_api_token: <bootstrap token>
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

- Bedrock / Vertex / Cloudflare: `just tofu cloud apply -replace=aws_iam_access_key.bifrost` (or `google_service_account_key.bifrost`, `cloudflare_api_token.caddy_dns01`), then `just sync-gateway-secrets` and `just deploy gateway`.
- A Virtual Key: change its value in `secrets/gateway.yaml`, `just deploy gateway`, update that Client.
