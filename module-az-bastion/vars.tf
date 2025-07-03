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

variable "sku" {
  type    = string
  default = ""
}

variable "bastion_subnetid" {
  type    = string
  default = ""
}

variable "publicip" {
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}