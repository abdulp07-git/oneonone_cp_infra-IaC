# Create Standard WAF Policy
#resource "azurerm_application_gateway_web_application_firewall_policy" "waf_policy" {
#  name                = var.waf_policy_name
#  resource_group_name = var.resource_group_name
#  location            = var.location

#  rule_set {
#    rule_set_type    = "OWASP"
#    rule_set_version = "3.2"
#  }

#  tags = var.tags
#}

# Public IP for Application Gateway
resource "azurerm_public_ip" "app_gateway_ip" {
  name                = var.public_ip_name
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Application Gateway with WAF policy
resource "azurerm_application_gateway" "app_gateway" {
  name                = var.gateway_name
  location            = var.location
  resource_group_name = var.resource_group_name

  sku {
    name     = "Standard_v2"
    tier     = "Standard_v2"
    capacity = 2
  }

  gateway_ip_configuration {
    name      = "app_gateway_ip_config"
    subnet_id = var.waf_subnet_id
  }

  frontend_ip_configuration {
    name                 = "frontend_ip_config"
    public_ip_address_id = azurerm_public_ip.app_gateway_ip.id
  }

  frontend_port {
    name = "frontend_port"
    port = 80
  }

  backend_address_pool {
    name = "default_backend_pool"
  }

  backend_http_settings {
    name                  = "default_http_settings"
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 60
  }

  http_listener {
    name                           = "http_listener"
    frontend_ip_configuration_name = "frontend_ip_config"
    frontend_port_name             = "frontend_port"
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = "routing_rule"
    rule_type                  = "Basic"
    http_listener_name         = "http_listener"
    backend_address_pool_name  = "default_backend_pool"
    backend_http_settings_name = "default_http_settings"
    priority                   = 1
  }

  # Associate WAF policy
 # firewall_policy_id = azurerm_application_gateway_web_application_firewall_policy.waf_policy.id

 # tags = var.tags
}

# Outputs
output "app_gateway_id" {
  description = "The ID of the Application Gateway"
  value       = azurerm_application_gateway.app_gateway.id
}
