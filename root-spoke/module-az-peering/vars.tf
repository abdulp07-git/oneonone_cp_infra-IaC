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
  type    = string
  default = ""
}

variable "remotevnetid" {
  type    = string
  default = ""
}

variable "allow_virtual_network_access" {
 type    = bool
}

variable "allow_forwarded_traffic" {
 type    = bool
}

variable "allow_gateway_transit" {
  type    = bool
}

variable "use_remote_gateways" {
  type    = bool
}