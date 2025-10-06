output "storage_account_name" {
  description = "The name of the storage account"
  value       = azurerm_storage_account.main.name
}

output "storage_account_id" {
  description = "The ID of the storage account"
  value       = azurerm_storage_account.main.id
}

# output "primary_blob_endpoint" {
#   description = "The primary blob endpoint URL"
#   value       = azurerm_storage_account.main.primary_blob_endpoint
# }

# output "container_name" {
#   description = "The name of the blob container"
#   value       = azurerm_storage_container.main.name
# }

# output "private_endpoint_ip" {
#   description = "Private endpoint IP address"
#   value       = data.azurerm_private_endpoint_connection.blob.private_service_connection[0].private_ip_address
# }

# output "frontdoor_origin_hostname" {
#   description = "Front Door origin hostname (without https://)"
#   value       = trimsuffix(replace(azurerm_storage_account.main.primary_blob_endpoint, "https://", ""), "/")
# }

# output "frontdoor_origin_path" {
#   description = "Front Door origin path (container path)"
#   value       = "/${azurerm_storage_container.main.name}"
# }

# output "full_origin_url" {
#   description = "Complete origin URL (blob endpoint + container)"
#   value       = "${azurerm_storage_account.main.primary_blob_endpoint}${azurerm_storage_container.main.name}"
# }

# output "private_endpoint_id" {
#   description = "Private endpoint ID"
#   value       = azurerm_private_endpoint.blob.id
# }

# output "private_endpoint_name" {
#   description = "Private endpoint name"
#   value       = azurerm_private_endpoint.blob.name
# }

output "storage_rg" {
  value = azurerm_storage_account.main.resource_group_name
}