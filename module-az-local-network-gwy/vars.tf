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
  description = "On-premises cidr"
  type = list(string)
  default = []
}

variable "onprem-pip" {
  description = "On-premises public IP's"
  type = string
  default = ""
}