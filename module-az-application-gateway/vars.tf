variable "name" {
  type    = string
  default = ""
}

variable "location" {
  type    = string
  default = ""
}

variable "zones" {
  default = []
}

variable "resourcegroup" {
  type    = string
  default = ""
}

variable "sku_tier" {
  type    = string
  default = ""
}

variable "capacity" {
  type    = string
  default = ""
}

variable "apgw_subnet" {
  type    = string
  default = ""
}

variable "appgw_publicip" {
  type    = string
  default = ""
}

variable "cert_data" {
  type    = string
  default = ""
}

variable "cert_password" {
  type    = string
  default = ""
}

variable "priority" {
  type    = string
  default = ""
}

variable "probepath" {
  type    = string
  default = ""
}

variable "probedomain" {
  type = string
  default = ""
}

variable "backendfqdns" {
  type    = list(string)
  default = []
}

variable "http_host_names" {
  type    = list(string)
  default = []
}

locals {
  backend_address_pool_name      = "${var.name}-beap"
  frontend_port_name             = "${var.name}-feport"
  frontend_ip_configuration_name = "${var.name}-feip"
  http_setting_name              = "${var.name}-be-htst"
  listener_name                  = "${var.name}-httpslstn"
  request_routing_rule_name      = "${var.name}-rqrt"
  redirect_configuration_name    = "${var.name}-rdrcfg"
  be-health-probe                = "be-health-probe"
}