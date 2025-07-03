resource "azurerm_role_assignment" "role-assign" {
  scope                = var.scope_id
  role_definition_name = var.role
  principal_id         = var.object_id
}
