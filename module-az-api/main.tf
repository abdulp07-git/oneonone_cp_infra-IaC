resource "azurerm_api_management_api" "api" {
  name                  = var.name
  resource_group_name   = var.resourcegroup
  api_management_name   = var.apim-name
  revision              = var.revision
  display_name          = var.display-name
  path                  = var.path
  protocols             = var.protocols
  subscription_required = false 
}