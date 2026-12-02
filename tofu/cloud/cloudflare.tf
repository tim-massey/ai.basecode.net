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
