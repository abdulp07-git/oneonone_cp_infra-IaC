variable "name" {
  type = string
}

variable "resourcegroup" {
  type = string
}

variable "location" {
  type = string
}

variable "tags" {
  type        = map(string)
  default     = {}
}

variable "pvtdnszoneid" {
  description = "grafana pvt dns zone ID taken from ovt dns module"
  type = string
}

variable "subnet" {
  description = "Subnet in which the grafana pvt dns zone need to attached"
  type = string
}