
data "azuread_client_config" "current" {}

resource "azuread_group" "acr-reader" {
  display_name     = "${var.name}-acr-reader"
  security_enabled = true

  owners = [
    data.azuread_client_config.current.object_id
  ]
  members = var.acr_readers
}

resource "azurerm_role_assignment" "role-assign" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azuread_group.acr-reader.object_id
}
