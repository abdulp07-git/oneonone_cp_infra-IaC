variable "resourcegroup" {
  type    = string
  default = ""
}

variable "fwname" {
  type    = string
  default = ""
}
variable "region" {
  type    = string
  default = ""
}

variable "source_subnet" {
  type    = list(string)
  default = []
}

variable "priority" {
  type = string
}

variable "env" {
  type = string
}