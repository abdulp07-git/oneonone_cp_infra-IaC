variable "name" {
  type    = string
  default = ""
}

variable "location" {
  type    = string
  default = ""
}

variable "resourcegroup" {
  type    = string
  default = ""
}

variable "vnetname" {
  description = "Name of the vnet"
  type    = string
  default = ""
}

variable "remotevnetid" {
  description = "Name of the remote vnet need to be pared"
  type    = string
  default = ""
}

variable "allow_virtual_network_access" {
  description = "Peering parameters"
  type    = bool
}

variable "allow_forwarded_traffic" {
  description = "Peering parameters"
  type    = bool
}

variable "allow_gateway_transit" {
  description = "Peering parameters"
  type    = bool
}

variable "use_remote_gateways" {
  description = "Peering parameters"
  type    = bool
}