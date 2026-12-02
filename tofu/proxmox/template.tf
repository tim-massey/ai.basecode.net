# The Debian 13 cloud image, downloaded by Proxmox itself and checksum-verified.
resource "proxmox_download_file" "debian13" {
  node_name           = var.node_name
  datastore_id        = var.image_datastore_id
  content_type        = "import"
  url                 = var.debian_image.url
  file_name           = basename(var.debian_image.url)
  checksum            = var.debian_image.checksum
  checksum_algorithm  = "sha512"
  overwrite_unmanaged = true
}

# The Template every Service VM is cloned from. Per-VM settings (user, SSH key,
# IP) are applied at clone time through cloud-init, not baked in here.
resource "proxmox_virtual_environment_vm" "debian13_template" {
  name        = "tpl-debian13"
  description = "Debian 13 cloud-init Template. Managed by OpenTofu (aigw repo)."
  node_name   = var.node_name
  vm_id       = var.template_vm_id
  template    = true
  started     = false
  tags        = ["template", "debian13", "opentofu"]

  machine       = "q35"
  bios          = "ovmf"
  scsi_hardware = "virtio-scsi-single"

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 2048
  }

  efi_disk {
    datastore_id = var.vm_datastore_id
    type         = "4m"
  }

  disk {
    datastore_id = var.vm_datastore_id
    import_from  = proxmox_download_file.debian13.id
    interface    = "scsi0"
    iothread     = true
    discard      = "on"
    ssd          = true
    size         = 8
  }

  initialization {
    datastore_id = var.vm_datastore_id
  }

  network_device {
    bridge = var.bridge
  }

  agent {
    enabled = true
  }

  serial_device {}

  operating_system {
    type = "l26"
  }
}
