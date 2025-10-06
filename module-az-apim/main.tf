resource "azurerm_api_management" "apim" {
  name                  = "${var.name}"
  location              = var.location
  resource_group_name   = var.resourcegroup
  publisher_name        = var.publisher-name
  publisher_email       = var.publisher-email
  sku_name              = var.apim-sku
  tags                  = var.tags

  identity {
    type = "UserAssigned"
    identity_ids = [ var.identity ]
  }

  virtual_network_type  = "Internal"
  virtual_network_configuration {
    subnet_id           = var.apim-subnet
  }
  

  
}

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

    lifecycle {
    ignore_changes = [
      gateway,
    ]
  }

}