# One Service VM: a full clone of the Template, configured by cloud-init with a
# static IP and the admin SSH key, plus a separate data disk for the service's state.
terraform {
  required_providers {
    proxmox = {
      source = "bpg/proxmox"
    }
  }
}

variable "name" { type = string }
variable "vm_id" { type = number }
variable "node_name" { type = string }
variable "template_vm_id" { type = number }
variable "datastore_id" { type = string }
variable "bridge" { type = string }
variable "cores" { type = number }
variable "memory_mb" { type = number }
variable "os_disk_gb" { type = number }
variable "data_disk_gb" { type = number }
variable "ipv4_cidr" { type = string }
variable "ipv4_gateway" { type = string }
variable "dns_servers" { type = list(string) }
variable "admin_user" { type = string }
variable "admin_ssh_keys" { type = list(string) }

resource "proxmox_virtual_environment_vm" "this" {
  name        = var.name
  description = "Service VM '${var.name}'. Managed by OpenTofu (aigw repo)."
  node_name   = var.node_name
  vm_id       = var.vm_id
  tags        = ["service", "opentofu", var.name]
  on_boot     = true

  clone {
    vm_id = var.template_vm_id
    full  = true
  }

  cpu {
    cores = var.cores
    type  = "host"
  }

  memory {
    dedicated = var.memory_mb
  }

  disk {
    datastore_id = var.datastore_id
    interface    = "scsi0"
    iothread     = true
    discard      = "on"
    ssd          = true
    size         = var.os_disk_gb
  }

  # Service state lives here; it is the only disk that gets backed up.
  disk {
    datastore_id = var.datastore_id
    interface    = "scsi1"
    iothread     = true
    discard      = "on"
    ssd          = true
    size         = var.data_disk_gb
    backup       = true
  }

  initialization {
    datastore_id = var.datastore_id

    ip_config {
      ipv4 {
        address = var.ipv4_cidr
        gateway = var.ipv4_gateway
      }
    }

    dns {
      servers = var.dns_servers
    }

    user_account {
      username = var.admin_user
      keys     = var.admin_ssh_keys
    }
  }

  network_device {
    bridge = var.bridge
  }

  agent {
    enabled = true
  }

  lifecycle {
    # cloud-init only runs on first boot; changing it later should not rebuild the VM.
    ignore_changes = [initialization]
  }
}

output "ipv4_address" {
  value = split("/", var.ipv4_cidr)[0]
}
