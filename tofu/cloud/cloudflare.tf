data "cloudflare_zone" "main" {
  filter = {
    name = var.dns_zone
  }
}

# Public record pointing at a private LAN IP: the TLS certificate is valid
# everywhere and no local DNS is needed (not proxied; Cloudflare can't reach it).
resource "cloudflare_dns_record" "gateway" {
  zone_id = data.cloudflare_zone.main.zone_id
  name    = "${var.gateway_hostname}.${var.dns_zone}"
  type    = "A"
  content = var.gateway_ip
  ttl     = 300
  proxied = false
  comment = "AI Gateway on the LAN. Managed by OpenTofu (aigw repo)."
}

data "cloudflare_api_token_permission_groups_list" "dns_write" {
  name = "DNS Write"
}

data "cloudflare_api_token_permission_groups_list" "zone_read" {
  name = "Zone Read"
}

# Token Caddy uses for ACME DNS-01 challenges: DNS edit on this zone only.
resource "cloudflare_api_token" "caddy_dns01" {
  name = "aigw-caddy-dns01"
  policies = [{
    effect = "allow"
    permission_groups = [
      { id = data.cloudflare_api_token_permission_groups_list.dns_write.result[0].id },
      { id = data.cloudflare_api_token_permission_groups_list.zone_read.result[0].id },
    ]
    resources = jsonencode({
      "com.cloudflare.api.account.zone.${data.cloudflare_zone.main.zone_id}" = "*"
    })
  }]
}
