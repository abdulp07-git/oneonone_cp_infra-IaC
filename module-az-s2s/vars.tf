variable "name" {
type = string
default = ""
}

variable "location" {
  type = string
  default = ""
}

variable "resourcegroup" {
  type = string
  default = ""
}

variable "vpn-gwy" {
  description = "VPN gateway "
  type = string
  default = ""
}

variable "local-gwy" {
  description = "local gateway"
  type = string
  default = ""
}

variable "shared-key" {
  description = "shared key for firewall authorization"
  type = string
  default = ""
}