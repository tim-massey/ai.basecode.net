# --- Shared ---
variable "budget_alert_email" {
  description = "Where budget alerts are sent"
  type        = string
  sensitive   = true
}

# --- AWS ---
variable "aws_region" {
  description = "Region the gateway calls Bedrock from (global. inference profiles)"
  type        = string
  default     = "ap-southeast-2"
}

variable "aws_profile" {
  description = "Local AWS CLI profile with admin rights (SSO)"
  type        = string
  default     = null
}

variable "aws_monthly_budget_usd" {
  type    = number
  default = 100
}

# --- GCP ---
variable "gcp_project_id" {
  description = "ID for the new GCP project (globally unique)"
  type        = string
}

variable "gcp_org_id" {
  description = "Numeric organization ID the project lives under"
  type        = string
}

variable "gcp_billing_account" {
  description = "Billing account ID, e.g. 0X0X0X-0X0X0X-0X0X0X"
  type        = string
  sensitive   = true
}

variable "gcp_monthly_budget" {
  description = "In the billing account's own currency (AUD). About USD 50."
  type        = number
  default     = 75
}

# --- Cloudflare ---
variable "cloudflare_api_token" {
  description = "Hand-made token: Zone DNS Edit + Zone Read on the zone only. Used by OpenTofu and Caddy."
  type        = string
  sensitive   = true
}

variable "dns_zone" {
  type    = string
  default = "basecode.net"
}

variable "gateway_hostname" {
  type    = string
  default = "aigw"
}

variable "gateway_ip" {
  description = "Gateway VM's static LAN IP (same value as in tofu/proxmox)"
  type        = string
}
