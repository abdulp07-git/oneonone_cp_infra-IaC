output "identity-id" {
  value = azurerm_user_assigned_identity.identity.id
}

output "identity-principle-id" {
  value = azurerm_user_assigned_identity.identity.principal_id
}