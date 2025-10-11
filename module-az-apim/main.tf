# ==========================================
# API Management (APIM) Module
# ==========================================
# This module creates an Azure API Management instance that serves as the
# central API gateway in the hub network architecture.
#
# Key Responsibilities:
# - Routes API requests to appropriate spoke environments based on subdomain
# - Enforces API policies (rate limiting, authentication, transformation)
# - Provides unified API management across all environments
# - Handles SSL termination with custom domains
# - Integrates with Application Gateway for public exposure
#
# Architecture Integration:
# - Deployed in hub VNet with Internal mode (private IP only)
# - Exposed publicly through Application Gateway + WAF
# - Routes traffic to AKS clusters in spoke VNets via peering
# - Uses managed identity to retrieve certificates from Key Vault
#
# Traffic Flow:
# Internet → App Gateway (WAF) → APIM (policy enforcement) → 
# Nginx Ingress (spoke) → AKS Services
#
# Routing Logic Example:
# - api-client-dev.domain.com → routes to dev spoke AKS
# - api-admin-uat.domain.com → routes to uat spoke AKS
# - Routing configured via API operation policies
# ==========================================

# ==========================================
# APIM Instance Configuration
# ==========================================

resource "azurerm_api_management" "apim" {
  name                  = "${var.name}"
  location              = var.location
  resource_group_name   = var.resourcegroup
  publisher_name        = var.publisher-name
  publisher_email       = var.publisher-email
  sku_name              = var.apim-sku
  tags                  = var.tags

# ==========================================
  # Managed Identity Configuration
  # ==========================================
  # User-assigned identity provides:
  # - Key Vault certificate access (no credential storage)
  # - Secure integration with Azure services
  # - RBAC-based permission model
  #
  # Required Key Vault permissions:
  # - Key Vault Secrets User (for certificate passwords)
  # - Key Vault Certificate User (for certificates)

  identity {
    type = "UserAssigned"
    identity_ids = [ var.identity ]
  }

# ==========================================
  # Virtual Network Integration
  # ==========================================
  # Internal mode configuration:
  # - APIM accessible only via private IP
  # - No direct public internet access
  # - Exposed externally through Application Gateway
  # - Enhanced security through network isolation

  virtual_network_type  = "Internal"
  virtual_network_configuration {
    subnet_id           = var.apim-subnet
  }
  

  
}


# ==========================================
# Custom Domain Configuration
# ==========================================
# Configures multiple custom domains for the APIM gateway endpoint.
# Each environment (dev, uat, prod) can have dedicated subdomains.
#
# Domain Configuration Strategy:
# - Wildcard domain for flexibility (*.domain.com)
# - Specific subdomains for each environment/service
# - All domains share the same wildcard certificate or have individual certs
#
# Example Configuration:
# Gateway 0: *.enftbazudev.jaspercolin.com (default, catch-all)
# Gateway 1: api-client-dev.enftbazudev.jaspercolin.com (dev client API)
# Gateway 2: api-admin-dev.enftbazudev.jaspercolin.com (dev admin API)
# Gateway 3-9: Additional environment-specific domains
#
# Certificate Management:
# - Certificates stored in Azure Key Vault
# - Retrieved using managed identity (no password exposure)
# - Automatic renewal support through Key Vault integration


resource "azurerm_api_management_custom_domain" "customhosts" {
  api_management_id = azurerm_api_management.apim.id

  gateway {
      host_name                     = var.domain-name[0]
      key_vault_certificate_id      = var.cert_data[0]
      certificate_password          = var.cert_password[0]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }
  gateway {
      host_name                     = var.domain-name[1]
      key_vault_certificate_id      = var.cert_data[1]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }
  gateway {
      host_name                     = var.domain-name[2]
      key_vault_certificate_id      = var.cert_data[2]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[3]
      key_vault_certificate_id      = var.cert_data[3]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[4]
      key_vault_certificate_id      = var.cert_data[4]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }
  gateway {
      host_name                     = var.domain-name[5]
      key_vault_certificate_id      = var.cert_data[5]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[6]
      key_vault_certificate_id      = var.cert_data[6]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[7]
      key_vault_certificate_id      = var.cert_data[7]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[8]
      key_vault_certificate_id      = var.cert_data[8]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[9]
      key_vault_certificate_id      = var.cert_data[9]
      default_ssl_binding           = true
      negotiate_client_certificate  = false
  }

# ==========================================
  # Lifecycle Management
  # ==========================================
  # Ignore gateway changes to prevent recreation during:
  # - Certificate renewals
  # - Domain additions/removals
  # - Certificate password rotations
  #
  # This allows manual updates without Terraform drift detection
  
    lifecycle {
    ignore_changes = [
      gateway,
    ]
  }

}