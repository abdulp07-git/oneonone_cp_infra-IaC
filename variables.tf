variable "hub_rg" {
  description = "The name of the resource group"
  type        = string
}

variable "location" {
  description = "The region where the resources will be deployed"
  type        = string
  default     = "central India"
}

variable "hub_name_vnet" {
  description = "The name of the virtual network"
  type        = string
}

variable "hub_address_space" {
  description = "The address space of the virtual network"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnets" {
  description = "A list of subnets with their name and address prefix"
  type = list(object({
    name           = string
    address_prefix = string
  }))
  default = [
    { name = "waf-subnet", address_prefix = "10.0.1.0/24" },
    { name = "backend-subnet", address_prefix = "10.0.2.0/24" }
  ]
}

# client vnet variables

variable "client_rg" {
  description = "The name of the resource group"
  type        = string
}

variable "client_name_vnet" {
  description = "The name of the virtual network"
  type        = string
}

variable "client_address_space" {
  description = "The address space of the virtual network"
  type        = list(string)
  default     = ["10.0.1.0/16"]
}

variable "client_subnets" {
  description = "A list of subnets with their name and address prefix"
  type = list(object({
    name           = string
    address_prefix = string
  }))
  default = [
    { name = "VM-subnet", address_prefix = "10.0.1.0/24" },
    { name = "cluster-subnet", address_prefix = "10.0.2.0/24" }
  ]
}

## client VM variables

variable "client_vm_password" {
  description = "client password for the VM"
  sensitive   = true
}

variable "client_vm_user" {
  description = "Client VM User"
  type = string
  
}