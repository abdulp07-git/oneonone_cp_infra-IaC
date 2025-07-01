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

variable "vnetid" {
  type    = string
  default = ""
}

variable "dbversion" {
  type    = string
  default = ""
}

variable "subnetid" {
  type    = string
  default = ""
}

variable "storagesize" {
  type    = string
  default = ""
}

variable "zone" {
  type    = string
  default = ""
}

variable "adminusername" {
  type    = string
  default = ""
}

variable "adminpassword" {
  type    = string
  default = ""
}

variable "sku_name" {
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}

variable "sku" {
  type    = string
  default = ""
}