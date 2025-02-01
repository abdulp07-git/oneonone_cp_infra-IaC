variable "location" {
  description = "Azure region"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "hub_vnet_name" {
  description = "Hub VNet name"
  type        = string
}

variable "spoke_vnet_name" {
  description = "Spoke VNet name"
  type        = string
}

variable "address_space" {
  description = "Address space for the VNet"
  type        = list(string)
}

variable "subnet_name" {
  description = "Subnet name"
  type        = string
}

variable "subnet_address_prefix" {
  description = "Subnet address prefix"
  type        = list(string)
}

variable "api_gateway_ip_name" {
  description = "API Gateway Public IP Name"
  type        = string
}

variable "app_gateway_name" {
  description = "Application Gateway name"
  type        = string
}

variable "tags" {
  description = "Tags for resources"
  type        = map(string)
}
