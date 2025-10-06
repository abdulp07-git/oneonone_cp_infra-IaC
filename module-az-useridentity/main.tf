resource "azurerm_user_assigned_identity" "identity" {
  name                = "${var.name}-identity"
  location            = var.location
  resource_group_name = var.resourcegroup
}