resource "azurerm_api_management" "apim" {
  name                  = "${var.name}-apim"
  location              = var.location
  resource_group_name   = var.resourcegroup
  publisher_name        = var.publisher-name
  publisher_email       = var.publisher-email
  sku_name              = var.apim-sku
}