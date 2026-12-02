locals {
  # One entry per Service VM. Add a service by adding an entry.
  services = {
    gateway = {
      vm_id        = 110
      cores        = 2
      memory_mb    = 4096
      os_disk_gb   = 16
      data_disk_gb = 20
      ipv4_cidr    = var.gateway_ipv4_cidr
    }
  }
}

module "service_vm" {
  source   = "./modules/service-vm"
  for_each = local.services

  name           = each.key
  vm_id          = each.value.vm_id
  node_name      = var.node_name
  template_vm_id = proxmox_virtual_environment_vm.debian13_template.vm_id
  datastore_id   = var.vm_datastore_id
  bridge         = var.bridge
  cores          = each.value.cores
  memory_mb      = each.value.memory_mb
  os_disk_gb     = each.value.os_disk_gb
  data_disk_gb   = each.value.data_disk_gb
  ipv4_cidr      = each.value.ipv4_cidr
  ipv4_gateway   = var.lan_gateway
  dns_servers    = var.dns_servers
  admin_user     = var.admin_user
  admin_ssh_keys = [trimspace(file(pathexpand(var.admin_ssh_public_key_path)))]
}

output "service_ips" {
  description = "Static IPv4 of each Service VM (feeds Ansible inventory and the cloud stack's DNS record)"
  value       = { for k, m in module.service_vm : k => m.ipv4_address }
}
