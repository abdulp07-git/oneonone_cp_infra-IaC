


resource "azuread_group" "aks-admin" {
  display_name     = "${var.name}-aks-admin"
  security_enabled = true

  owners = [
    data.azuread_client_config.current.object_id
  ]
  members = var.aks_admins
}

resource "azurerm_role_assignment" "role-aks-admin" {
  scope                = var.aks_id
  role_definition_name = "Azure Kubernetes Service Cluster Admin Role"
  principal_id         = azuread_group.aks-admin.object_id
}
