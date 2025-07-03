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

variable "vmsize" {
  type    = string
  default = ""
}

variable "subnetid" {
  type    = string
  default = ""
}

variable "min_node_count" {
  type    = string
  default = ""
}

variable "max_node_count" {
  type    = string
  default = ""
}

variable "aksversion" {
  type    = string
  default = ""
}

variable "sku" {
  type    = string
  default = ""
}

variable "dnszone" {
  type    = string
  default = ""
}

variable "aks_svc_cidr" {
  type    = list(string)
  default = []
}


variable "aks_svc_dns_ip" {
  type    = string
  default = ""
}

variable "aksdnszoneid" {
  type    = string
  default = ""
}
