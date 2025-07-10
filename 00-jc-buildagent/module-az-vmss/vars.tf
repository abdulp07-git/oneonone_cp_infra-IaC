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

variable "subnetid" {
  type    = string
  default = ""
}

variable "imagename" {
  type    = string
  default = ""
}

variable "sku" {
  type    = string
  default = ""
}

variable "instance_count" {
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}

variable "image_rg" {
  type = string
}