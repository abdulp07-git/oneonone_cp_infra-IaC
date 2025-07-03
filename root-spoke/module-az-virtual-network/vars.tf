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

variable cidr {
    type = list
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}