resource "azurerm_api_management" "apim" {
  name                  = "${var.name}-apim"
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
  
  
  hostname_configuration {
    proxy {
      host_name                     = "${var.domain-name}"
      certificate                   = var.cert_data
      certificate_password          = var.cert_password
      default_ssl_binding           = true
      negotiate_client_certificate  = false

    }
  }
  
}