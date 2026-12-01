variable "prefix" {
  type = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "vnet_address_space" {
  type = list(string)
}

variable "subnet_address_prefix" {
  type = string
}

variable "my_ip" {
  type      = string
  sensitive = true
}

variable "tags" {
  type    = map(string)
  default = {}
}