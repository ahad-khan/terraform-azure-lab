variable "prefix" {
    type = string
}

variable "location" {
    type = string
}

variable "resource_group_name" {
    type = string
}

variable "subnet_id" {
    type = string
}

variable "vm_size" {
    type = string
}

variable "vm_zone" {
    type = string
}

variable "admin_username" {
    type = string
}

variable "ssh_public_key" {
    description = "Contents of the public key, not the path"
    type        = string
}

variable "tags" {
    type    = map(string)
    default = {}
}