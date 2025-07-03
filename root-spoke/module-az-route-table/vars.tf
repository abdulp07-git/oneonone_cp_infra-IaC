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

variable "fwprivateip" {
  type    = string
  default = ""
}

variable "fwpublicip" {
  type    = string
  default = ""
}

variable "subnetid" {
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}