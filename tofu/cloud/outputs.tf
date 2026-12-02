# Consumed by `just sync-gateway-secrets`, which copies them into
# secrets/gateway-cloud.yaml for Ansible.
output "gateway_fqdn" {
  value = cloudflare_dns_record.gateway.name
}

output "bedrock_region" {
  value = var.aws_region
}

output "bedrock_access_key_id" {
  value     = aws_iam_access_key.bifrost.id
  sensitive = true
}

output "bedrock_secret_access_key" {
  value     = aws_iam_access_key.bifrost.secret
  sensitive = true
}

output "vertex_project_id" {
  value = google_project.aigw.project_id
}

output "vertex_credentials_b64" {
  description = "Base64 service-account JSON, as Bifrost's auth_credentials expects"
  value       = google_service_account_key.bifrost.private_key
  sensitive   = true
}

# The same hand-made, zone-scoped DNS token OpenTofu uses; Caddy needs it for
# ACME DNS-01. Passed through so secrets/cloud.yaml stays the single source.
output "cloudflare_dns01_token" {
  value     = var.cloudflare_api_token
  sensitive = true
}
