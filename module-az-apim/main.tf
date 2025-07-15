resource "azurerm_api_management" "apim" {
  name                  = "${var.name}"
  location              = var.location
  resource_group_name   = var.resourcegroup
  publisher_name        = var.publisher-name
  publisher_email       = var.publisher-email
  sku_name              = var.apim-sku
  tags                  = var.tags

  virtual_network_type  = "Internal"
  virtual_network_configuration {
    subnet_id           = var.apim-subnet
  }
  

  
}

resource "azurerm_api_management_custom_domain" "customhosts" {
  api_management_id = azurerm_api_management.apim.id

  gateway {
      host_name                     = var.domain-name[0]
      certificate                   = filebase64("${path.cwd}/../certs/${var.cert_data[0]}")
      certificate_password          = var.cert_password[0]
      default_ssl_binding           = false
      negotiate_client_certificate  = false
  }
  
  gateway {
      host_name                     = var.domain-name[1]
      certificate                   = filebase64("${path.cwd}/../certs/${var.cert_data[1]}")
      certificate_password          = var.cert_password[1]
      default_ssl_binding           = false
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[2]
      certificate                   = filebase64("${path.cwd}/../certs/${var.cert_data[2]}")
      certificate_password          = var.cert_password[2]
      default_ssl_binding           = false
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[3]
      certificate                   = filebase64("${path.cwd}/../certs/${var.cert_data[3]}")
      certificate_password          = var.cert_password[3]
      default_ssl_binding           = false
      negotiate_client_certificate  = false
  }
  
  gateway {
      host_name                     = var.domain-name[4]
      certificate                   = filebase64("${path.cwd}/../certs/${var.cert_data[4]}")
      certificate_password          = var.cert_password[4]
      default_ssl_binding           = false
      negotiate_client_certificate  = false
  }

  gateway {
      host_name                     = var.domain-name[5]
      certificate                   = filebase64("${path.cwd}/../certs/${var.cert_data[5]}")
      certificate_password          = var.cert_password[5]
      default_ssl_binding           = false
      negotiate_client_certificate  = false
  }
  gateway {
      host_name                     = var.domain-name[6]
      certificate                   = filebase64("${path.cwd}/../certs/${var.cert_data[6]}")
      certificate_password          = var.cert_password[6]
      default_ssl_binding           = false
      negotiate_client_certificate  = false
  }
}