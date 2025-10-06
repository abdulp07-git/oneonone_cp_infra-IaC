resource "azurerm_application_gateway" "network" {
  name                = "${var.name}-app-gateway"
  resource_group_name = var.resourcegroup
  location            = var.location
  zones               = var.zones
  firewall_policy_id  = var.waf-policy-id

  identity {
    type = "UserAssigned"
    identity_ids = [ var.identity ]
  }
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

  # Updated backend HTTP settings for better large header handling
  backend_http_settings {
    name                  = local.http_setting_name
    cookie_based_affinity = "Disabled"
    port                  = 443
    protocol              = "Https"
    request_timeout       = 120  # Increased from 60 to 120 seconds
    pick_host_name_from_backend_address = false
    host_name             = null
    probe_name            = local.be-health-probe
    
    # Enable connection draining for graceful shutdowns
    connection_draining {
      enabled           = true
      drain_timeout_sec = 60
    }
  }

  ssl_certificate {
    name                = "${var.name}-cert"
    key_vault_secret_id = var.cert_data
  }

  ssl_policy {
    policy_name      = "AppGwSslPolicy20220101"
    policy_type      = "Predefined"        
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
    priority                   = var.priority
    rule_type                  = "Basic"
    http_listener_name         = local.listener_name
    backend_address_pool_name  = local.backend_address_pool_name
    backend_http_settings_name = local.http_setting_name
  }

  probe {
    name              = local.be-health-probe
    host              = var.probedomain
    interval          = 120
    timeout           = 120
    unhealthy_threshold  = 3
    path                                      = var.probepath
    pick_host_name_from_backend_http_settings = false
    protocol                                  = "Https"
    
    match {
      status_code = ["200-399"]
    }
  }
}