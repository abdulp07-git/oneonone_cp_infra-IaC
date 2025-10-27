resource "azurerm_api_management_api" "websocket_api" {
  name                  = var.name
  resource_group_name   = var.resourcegroup
  api_management_name   = var.apim-name
  api_type              = "websocket"
  revision              = "1"
  display_name          = var.display-name
  path                  = var.path
  protocols             = ["ws", "wss"]
  subscription_required = false
  service_url           = var.service_url
}


