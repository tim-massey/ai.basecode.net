variable "proxmox_endpoint" {
  description = "Proxmox API URL, e.g. https://pve.lan:8006/"
  type        = string
}

variable "proxmox_api_token" {
  description = "API token as 'user@realm!tokenid=secret' (from secrets/proxmox.yaml)"
  type        = string
  sensitive   = true
}

variable "proxmox_insecure_tls" {
  description = "Skip TLS verification (Proxmox ships a self-signed certificate)"
  type        = bool
  default     = true
}

variable "node_name" {
  description = "Proxmox node name"
  type        = string
  default     = "pve"
}

variable "image_datastore_id" {
  description = "Datastore that accepts 'import' content, for the downloaded cloud image"
  type        = string
  default     = "local"
}

variable "vm_datastore_id" {
  description = "Datastore for VM disks"
  type        = string
  default     = "local-lvm"
}

variable "bridge" {
  description = "Network bridge VMs attach to"
  type        = string
  default     = "vmbr0"
}

variable "debian_image" {
  description = "Pinned Debian 13 genericcloud build. Bump url and checksum together."
  type = object({
    url      = string
    checksum = string
  })
  default = {
    url      = "https://cloud.debian.org/images/cloud/trixie/20261123-2671/debian-13-genericcloud-amd64-20261123-2671.qcow2"
    checksum = "76488ba3bea2349cc595fedad7748b8ba98d6b36da398eaf2bbbae3db896ba1017d4ff41cd277926784cef2c1c11145a0d600f9b4afde9b8f174d698db0cda03"
  }
}

variable "template_vm_id" {
  description = "VM ID of the Debian 13 Template"
  type        = number
  default     = 9000
}

variable "gateway_ipv4_cidr" {
  description = "Static IP of the gateway VM in CIDR form, outside the router's DHCP pool, e.g. 192.168.0.20/24"
  type        = string
}

variable "lan_gateway" {
  description = "LAN default gateway"
  type        = string
  default     = "192.168.0.1"
}

variable "dns_servers" {
  # Not the router (192.168.0.1): its DNS forwarder answers REFUSED.
  description = "DNS resolvers for Service VMs"
  type        = list(string)
  default     = ["1.1.1.1", "1.0.0.1"]
}

variable "admin_user" {
  description = "Admin login created by cloud-init on every Service VM"
  type        = string
  default     = "admin"
}

variable "admin_ssh_public_key_path" {
  description = "Public key authorised for the admin user"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
