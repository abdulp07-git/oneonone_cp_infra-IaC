variable "hub_name_vnet" {
  description = "The name of the virtual network"
  type        = string
}

variable "client_name_vnet" {
  description = "The name of the virtual network"
  type        = string
}

variable "hub_rg" {
  description = "The name of the resource group"
  type        = string
}

variable "client_rg" {
  description = "The name of the resource group"
  type        = string
}

variable "hub_vnet_id" {
  description = "The ID of the hub VNet"
  type        = string
}

variable "client_vnet_id" {
  description = "The ID of the hub VNet"
  type        = string
}
