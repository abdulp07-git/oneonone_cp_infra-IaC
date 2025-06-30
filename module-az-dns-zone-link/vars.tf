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

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}

variable "dnszonename" {
  type    = string
  default = ""
}

variable "remotevnetid" {
  type    = string
  default = ""
}