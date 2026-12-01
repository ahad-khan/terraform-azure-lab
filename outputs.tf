output "ssh_command" {
  value = "ssh ${var.admin_username}@${module.vm.public_ip}"
}