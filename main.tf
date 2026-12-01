locals {
  common_tags = merge(var.tags, {
    managed_by = "Terraform"
    project    = var.prefix
  })
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${var.prefix}"
  location = var.location
  tags     = local.common_tags
}

module "network" {
  source = "./modules/network"

  prefix                = var.prefix
  location              = azurerm_resource_group.main.location
  resource_group_name   = azurerm_resource_group.main.name
  vnet_address_space    = var.vnet_address_space
  subnet_address_prefix = var.subnet_address_prefix
  my_ip                 = var.my_ip
  tags                  = local.common_tags
}

module "vm" {
  source = "./modules/vm"

  prefix              = var.prefix
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = module.network.subnet_id
  vm_size             = var.vm_size
  vm_zone             = var.vm_zone
  admin_username      = var.admin_username
  ssh_public_key      = file(pathexpand(var.ssh_public_key_path))
  tags                = local.common_tags
}

moved {
  from = azurerm_virtual_network.main
  to   = module.network.azurerm_virtual_network.main
}

moved {
  from = azurerm_subnet.vm
  to   = module.network.azurerm_subnet.vm
}

moved {
  from = azurerm_network_security_group.vm
  to   = module.network.azurerm_network_security_group.vm
}

moved {
  from = azurerm_subnet_network_security_group_association.vm
  to   = module.network.azurerm_subnet_network_security_group_association.vm
}

moved {
  from = azurerm_public_ip.vm
  to   = module.vm.azurerm_public_ip.vm
}

moved {
  from = azurerm_network_interface.vm
  to   = module.vm.azurerm_network_interface.vm
}

moved {
  from = azurerm_linux_virtual_machine.vm
  to   = module.vm.azurerm_linux_virtual_machine.vm
}