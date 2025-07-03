variable "name" {
type = string
default = ""
}

variable "location" {
  type = string
  default = ""
}

variable "resourcegroup" {
  type = string
  default = ""
}

variable "onprem-cidr" {
  type = list(string)
  default = []
}

variable "onprem-pip" {
  type = string
  default = ""
}



