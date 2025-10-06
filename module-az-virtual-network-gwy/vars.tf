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

variable "gwysubnet" {
  description = "Gateway subnet"
  type = string
  default = ""
}

variable "vpn_gwy_pip" {
  description = "vpn gateway public IP"
  type = string
  default = ""
}
