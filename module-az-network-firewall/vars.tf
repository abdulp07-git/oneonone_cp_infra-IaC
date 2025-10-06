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

variable "sku" {
  description = "Azure firewall SKU"
  type    = string
  default = ""
}

variable "sku_tier" {
  description = "Azure firewall SKU tier"
  type    = string
  default = ""
}

variable "subnet" {
  description = "Azure firewall subnet"
  type    = string
  default = ""
}

variable "publicip" {
  description = "Azure firewall pip"
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}

variable "mngmnt_pip" {
  description = "Azure firewall management PIP"
  type = string
}

variable "mngmnt_subnet" {
  description = "Azure firewall management subnet"
  type = string
}