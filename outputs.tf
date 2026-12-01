output "ssh_command" {
  value = "ssh azureuser@${azurerm_public_ip.vm.ip_address}"
}