
resource "azurerm_application_gateway" "network" {
  name                = "${var.name}-app-gateway"
  resource_group_name = var.resourcegroup
  location            = var.location

  sku {
    name     = var.sku_tier
    tier     = var.sku_tier
    capacity = var.capacity
  }

  gateway_ip_configuration {
    name      = "${var.name}-gateway-ip-configuration"
    subnet_id = var.apgw_subnet
  }

  frontend_port {
    name = local.frontend_port_name
    port = 443
  }

  frontend_ip_configuration {
    name                 = local.frontend_ip_configuration_name
    public_ip_address_id = var.appgw_publicip
  }

  backend_address_pool {
    name = local.backend_address_pool_name
    fqdns = var.backendfqdns
  }

  backend_http_settings {
    name                  = local.http_setting_name
    cookie_based_affinity = "Disabled"
    path                  = "/path1/"
    port                  = 443
    protocol              = "Https"
    request_timeout       = 60
    pick_host_name_from_backend_address = false
    host_name = null
  }

  ssl_certificate {
    name     = "${var.name}-cert"
    data     = var.cert_data
    password = var.cert_password
  }

  http_listener {
    name                           = local.listener_name
    frontend_ip_configuration_name = local.frontend_ip_configuration_name
    frontend_port_name             = local.frontend_port_name
    protocol                       = "Https"
    ssl_certificate_name           = "${var.name}-cert"
    host_names                     = var.http_host_names
  }

  request_routing_rule {
    name                       = local.request_routing_rule_name
    priority                   = 9
    rule_type                  = "Basic"
    http_listener_name         = local.listener_name
    backend_address_pool_name  = local.backend_address_pool_name
    backend_http_settings_name = local.http_setting_name
  }
}