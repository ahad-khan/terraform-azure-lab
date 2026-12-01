variable "subscription_id" {
  type = string
}

variable "location" {
  description = "The Azure region to deploy resources in."
  type        = string
  default     = "uksouth"
}

variable "prefix" {
  description = "Prefix for all resources."
  type        = string
  default     = "tflab"

  validation {
    condition     = can(regex("^[a-zA-Z0-9]{3,12}$", var.prefix))
    error_message = "The prefix must be between 3 and 12 alphanumeric characters."
  }
}

variable "my_ip" {
  description = "Your public IP address for SSH access in CIDR notation."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", var.my_ip))
    error_message = "The my_ip variable must be a valid CIDR notation (e.g., 192.168.1.0/24)."

  }
}

variable "vnet_address_space" {
  description = "The address space for the virtual network."
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_address_prefix" {
  description = "The address prefix for the VM subnet."
  type        = string
  default     = "10.0.1.0/24"
}

variable "vm_size" {
  description = "The size of the virtual machine."
  type        = string
  default     = "Standard_B1s"
}

variable "vm_zone" {
  description = "The availability zone for the virtual machine."
  type        = string
  default     = "1"

  validation {
    condition     = can(regex("^[1-3]$", var.vm_zone))
    error_message = "The vm_zone variable must be a valid availability zone (1, 2, or 3)."
  }
}

variable "admin_username" {
  description = "The admin username for the virtual machine."
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  description = "The path to the SSH public key for the virtual machine."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "tags" {
  description = "A map of tags to assign to resources."
  type        = map(string)
  default = {
    Environment = "Lab"
    Project     = "TerraformAzureLab"
    owner       = "ahad-khan"
  }
}