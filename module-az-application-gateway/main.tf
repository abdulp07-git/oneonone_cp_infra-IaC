# ==========================================
# Application Gateway with WAF Module
# ==========================================
# This module creates an Azure Application Gateway v2 with Web Application Firewall
# that serves as the internet-facing entry point for the hub-spoke architecture.
#
# Key Responsibilities:
# - Public endpoint for all inbound traffic (*.domain.com)
# - Layer 7 load balancing with SSL/TLS termination
# - Web Application Firewall (WAF) protection against OWASP threats
# - Health monitoring and automatic traffic routing
# - Integration with APIM backend in Internal VNet mode
#
# Architecture Role:
# - Positioned at the hub network edge
# - Receives all internet traffic on public IP
# - Terminates SSL and performs WAF filtering
# - Forwards clean traffic to APIM private IP
# - APIM then routes to appropriate spoke environment
#
# Traffic Flow:
# Internet (HTTPS:443) → App Gateway Public IP → 
# WAF Filtering → SSL Termination → 
# Backend Pool (APIM Private IP) → APIM (policy enforcement) →
# Spoke AKS clusters
#
# High Availability:
# - Zone-redundant deployment across availability zones
# - Multiple backend pool members for redundancy
# - Health probes ensure traffic only to healthy backends
# - Connection draining for graceful updates
# ==========================================

resource "azurerm_application_gateway" "network" {
  name                = "${var.name}-app-gateway"
  resource_group_name = var.resourcegroup
  location            = var.location
  zones               = var.zones
  firewall_policy_id  = var.waf-policy-id

# ==========================================
  # Managed Identity Configuration
  # ==========================================
  # User-assigned identity enables secure access to:
  # - Azure Key Vault for SSL certificate retrieval
  # - No credential storage required
  # - RBAC-based permissions (Key Vault Certificate User role)

  identity {
    type = "UserAssigned"
    identity_ids = [ var.identity ]
  }

# ==========================================
  # SKU Configuration
  # ==========================================
  # WAF_v2 provides:
  # - Layer 7 load balancing
  # - Web Application Firewall
  # - Auto-scaling capabilities
  # - Zone redundancy support
  # - Better performance than v1
  sku {
    name     = var.sku_tier
    tier     = var.sku_tier
    capacity = var.capacity
  }

# ==========================================
  # Gateway IP Configuration
  # ==========================================
  # Associates the gateway with its dedicated subnet
  # This subnet must not contain any other resources

  gateway_ip_configuration {
    name      = "${var.name}-gateway-ip-configuration"
    subnet_id = var.apgw_subnet
  }

# ==========================================
  # Frontend Port Configuration
  # ==========================================
  # Defines the port on which the gateway listens for HTTPS traffic
  frontend_port {
    name = local.frontend_port_name
    port = 443
  }

# ==========================================
  # Frontend IP Configuration
  # ==========================================
  # Associates the public IP with the gateway frontend
  # This is the internet-facing IP address that clients connect to

  frontend_ip_configuration {
    name                 = local.frontend_ip_configuration_name
    public_ip_address_id = var.appgw_publicip
  }

 # ==========================================
  # Backend Address Pool
  # ==========================================
  # Defines the APIM backend endpoints
  # In Internal APIM mode, these are private IP addresses
  #
  # The gateway distributes traffic across all FQDNs in the pool
  # Health probes determine which backends are available
  backend_address_pool {
    name = local.backend_address_pool_name
    fqdns = var.backendfqdns
  }

# ==========================================
  # Backend HTTP Settings
  # ==========================================
  # Configures how the gateway communicates with backend (APIM)
  #
  # Enhanced configuration for large header handling:
  # - Increased timeout for complex API operations
  # - HTTPS backend protocol (APIM uses SSL)
  # - Connection draining for graceful shutdowns
  # - Custom health probe for accurate backend monitoring
 
  backend_http_settings {
    name                  = local.http_setting_name
    cookie_based_affinity = "Disabled"
    port                  = 443
    protocol              = "Https"
    request_timeout       = 120  # Increased from 60 to 120 seconds

     # Use custom host header (not backend FQDN)
    # This allows multiple custom domains on single APIM instance
    pick_host_name_from_backend_address = false
    host_name             = null
    probe_name            = local.be-health-probe
    
    # ==========================================
    # Connection Draining Configuration
    # ==========================================
    # Enables graceful shutdown during:
    # - Backend maintenance
    # - APIM updates
    # - Scale-down operations
    #
    # Existing connections complete within drain_timeout_sec
    # New connections route to healthy backends
    connection_draining {
      enabled           = true
      drain_timeout_sec = 60
    }
  }

 # ==========================================
  # SSL Certificate Configuration
  # ==========================================
  # Certificate retrieved from Key Vault using managed identity
  # Supports wildcard and multi-SAN certificates for multiple domains
  #
  # Certificate must be valid for all hostnames in http_host_names

  ssl_certificate {
    name                = "${var.name}-cert"
    key_vault_secret_id = var.cert_data
  }

# ==========================================
  # SSL Policy Configuration
  # ==========================================
  # Uses Azure's predefined secure SSL policy
  # AppGwSslPolicy20220101 includes:
  # - TLS 1.2 minimum (TLS 1.0/1.1 disabled)
  # - Strong cipher suites only
  # - PFS (Perfect Forward Secrecy) enabled
  ssl_policy {
    policy_name      = "AppGwSslPolicy20220101"
    policy_type      = "Predefined"        
  }

# ==========================================
  # HTTPS Listener Configuration
  # ==========================================
  # Listens for incoming HTTPS traffic on port 443
  # Routes based on hostname matching (SNI)
  #
  # Host-based routing:
  # - Matches against http_host_names list
  # - Supports wildcard domains (*.domain.com)
  # - Rejects requests with non-matching Host headers

  http_listener {
    name                           = local.listener_name
    frontend_ip_configuration_name = local.frontend_ip_configuration_name
    frontend_port_name             = local.frontend_port_name
    protocol                       = "Https"
    ssl_certificate_name           = "${var.name}-cert"
    host_names                     = var.http_host_names
  }

# ==========================================
  # Request Routing Rule
  # ==========================================
  # Routes matched requests to the APIM backend pool
  #
  # Rule Type: Basic
  # - All matching traffic goes to single backend pool
  # - Path-based routing handled by APIM, not gateway
  # - Priority determines rule evaluation order


###  ORIGINAL ROUTING RULE ####
  # request_routing_rule {
  #   name                       = local.request_routing_rule_name
  #   priority                   = var.priority
  #   rule_type                  = "Basic"
  #   http_listener_name         = local.listener_name
  #   backend_address_pool_name  = local.backend_address_pool_name
  #   backend_http_settings_name = local.http_setting_name
  # }

  # MODIFIED: Change to path-based routing
  request_routing_rule {
    name                        = local.request_routing_rule_name
    priority                    = var.priority
    rule_type                   = "PathBasedRouting"
    http_listener_name          = local.listener_name
    url_path_map_name           = local.nginx-path-map-name
    backend_address_pool_name   = local.backend_address_pool_name
    backend_http_settings_name  = local.http_setting_name
  }


# ==========================================
  # Health Probe Configuration
  # ==========================================
  # Monitors APIM backend health to ensure traffic routing to healthy instances
  #
  # Probe Strategy:
  # - Sends HTTPS requests to specific health endpoint
  # - Uses custom domain (not backend IP) to verify end-to-end config
  # - Longer intervals and timeouts for stability
  # - Multiple unhealthy responses trigger backend removal
  #
  # Health Check Flow:
  # Gateway → HTTPS probe → APIM custom domain → health endpoint
  # Response 200-399 = healthy, other = unhealthy
  probe {
    name              = local.be-health-probe
    host              = var.probedomain
    interval          = 120
    timeout           = 120
    unhealthy_threshold  = 3
    path                                      = var.probepath

    # Use custom host header (not backend IP)
    # Validates complete SSL and domain configuration
    pick_host_name_from_backend_http_settings = false
    protocol                                  = "Https"
    
    match {
      status_code = ["200-399"]
    }
  }

  ############## WEB SOCKET MODIFICATION #################


  # DEV #
  backend_address_pool {
    name         = local.nginx-dev-backend-pool
    ip_addresses = [var.nginx_dev_ingress_ip]
  }

  backend_http_settings {
    name                                = local.nginx-dev-backend-settings
    cookie_based_affinity               = "Disabled"
    port                                = 80
    protocol                            = "Http"
    request_timeout                     = 180
    pick_host_name_from_backend_address = false
    host_name                           = var.websocket_host_name
    probe_name                          = local.nginx-dev-probe_name
    connection_draining {
      enabled           = false
      drain_timeout_sec = 500
    }    
  }



  probe {
  name                                      = local.nginx-dev-probe_name
  host                                      = var.nginx_dev_probe_host
  interval                                  = 30
  timeout                                   = 30
  unhealthy_threshold                       = 3
  path                                      = var.nginx_dev_probe_path
  pick_host_name_from_backend_http_settings = false
  protocol                                  = "Http"
  port                                      = 80
  
  match {
    status_code = ["200-399"]
  }
}


# UAT WEBSOCKET #

backend_address_pool {
  name         = local.nginx-uat-backend-pool
  ip_addresses = [var.nginx_uat_ingress_ip]
}

backend_http_settings {
  name                                = local.nginx-uat-backend-settings
  cookie_based_affinity               = "Disabled"
  port                                = 80
  protocol                            = "Http"
  request_timeout                     = 180
  pick_host_name_from_backend_address = false
  host_name                           = var.websocket_uat_host_name
  probe_name                          = local.nginx-uat-probe_name
  connection_draining {
    enabled           = false
    drain_timeout_sec = 500
  }    
}

probe {
  name                                      = local.nginx-uat-probe_name
  host                                      = var.nginx_uat_probe_host
  interval                                  = 30
  timeout                                   = 30
  unhealthy_threshold                       = 3
  path                                      = var.nginx_uat_probe_path
  pick_host_name_from_backend_http_settings = false
  protocol                                  = "Http"
  port                                      = 80
  
  match {
    status_code = ["200-399"]
  }
}


############## URL PATH MAP WITH BOTH DEV AND UAT #################
  url_path_map {
    name                               = local.nginx-path-map-name
    default_backend_address_pool_name  = local.backend_address_pool_name
    default_backend_http_settings_name = local.http_setting_name

     # DEV WebSocket path rule
    path_rule {
      name                       = "websocket-direct-to-nginx-dev"
      paths                      = ["/api/conference-schedule/v1/ws-dev/*"]
      backend_address_pool_name  = local.nginx-dev-backend-pool
      backend_http_settings_name = local.nginx-dev-backend-settings
    }
    # UAT WebSocket path rule
    path_rule {
      name                       = "websocket-direct-to-nginx-uat"
      paths                      = ["/api/conference-schedule/v1/ws-uat/*"]
      backend_address_pool_name  = local.nginx-uat-backend-pool
      backend_http_settings_name = local.nginx-uat-backend-settings
    }

  }



############# WEBSOCKET CUSTOM END HERE ######################



}