variable "name" {
  description = "Application gateway name"
  type    = string
  default = ""
}

variable "location" {
  description = "app gwy location"
  type    = string
  default = ""
}

variable "zones" {
  description = "app gwy zones"
  default = []
}

variable "identity" {
  description = "identity created for app gwy taken from app gwy identity module"
  type    = string
}
variable "resourcegroup" {
  description = "app gwy resource group"
  type    = string
  default = ""
}

variable "sku_tier" {
  description = "app gwy sku"
  type    = string
  default = ""
}

variable "capacity" {
  description = "Number of instances for SKUs"
  type    = string
  default = ""
}

variable "apgw_subnet" {
  description = "Subnet for app gwy"
  type    = string
  default = ""
}

variable "appgw_publicip" {
  description = "app gwy pip taken from the public IP module"
  type    = string
  default = ""
}

variable "cert_data" {
  description = "app gwy domain certificate"
  type    = string
  default = ""
}

variable "cert_password" {
  description = "app gwy cert password"
  type    = string
  default = ""
}

variable "priority" {
  description = "route priority"
  type    = string
  default = ""
}

variable "probepath" {
  description = "Health probe path"
  type    = string
  default = ""
}

variable "probedomain" {
  description = "Health probe domain"
  type = string
  default = ""
}

variable "backendfqdns" {
  description = "Backend FQDNS"
  type    = list(string)
  default = []
}

variable "http_host_names" {
  description = "Host names for listeners"
  type    = list(string)
  default = []
}

# locals used for naming app gwy components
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

variable "waf-policy-id" {
  type = string
}
