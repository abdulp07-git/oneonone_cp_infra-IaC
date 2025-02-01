variable "client_name_vnet" {
  description = "The name of the virtual network"
  type        = string
}

variable "client_rg" {
  description = "The name of the resource group where the VNet is created"
  type        = string
}

variable "location" {
  description = "The location for the virtual network"
  type        = string
}

variable "client_address_space" {
  description = "The address space of the virtual network"
  type        = list(string)
  default     = []  # Optional: prevents issues if no value is provided
}


variable "subnets" {
  description = "A map of subnets with their name and address prefix"
  type = map(object({
    name           = string
    address_prefix = string
  }))
}

