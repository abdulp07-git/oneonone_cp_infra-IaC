variable "hub_name_vnet" {
  description = "The name of the virtual network"
  type        = string
}

variable "hub_rg" {
  description = "The name of the resource group where the VNet is created"
  type        = string
}

variable "location" {
  description = "The location for the virtual network"
  type        = string
}

variable "hub_address_space" {
  description = "The address space of the virtual network"
  type        = list(string)
}

variable "subnets" {
  description = "A map of subnets with their name and address prefix"
  type = map(object({
    name           = string
    address_prefix = string
  }))
  default = {
    "waf-subnet"     = { name = "waf-subnet", address_prefix = "10.0.1.0/24" },
    "backend-subnet" = { name = "backend-subnet", address_prefix = "10.0.2.0/24" }
  }
}

