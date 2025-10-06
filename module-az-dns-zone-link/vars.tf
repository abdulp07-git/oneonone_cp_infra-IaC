variable "name" {
  description = "Name of the DNS zone link"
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
  description = "Name of the DNS zone taken from the DNS zone module"
  type    = string
  default = ""
}

variable "vnetid" {
  description = "Vnet ID to which the DNS zone need to be linked. Taken from the Vnet id"
  type    = string
  default = ""
}