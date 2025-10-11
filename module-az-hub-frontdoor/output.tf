# ============================================
# Azure Front Door Outputs
# ============================================
# Exports Front Door profile and endpoint IDs
# for use in spoke modules (origin configuration)

output "frontdoor_profile_id" {
  description = "Resource ID of the Front Door profile. Used to create origin groups in spoke modules."
  value       = azurerm_cdn_frontdoor_profile.main.id
}

output "frontdoor_endpoint_id" {
  description = "Resource ID of the Front Door endpoint. Used to create routes in spoke modules."
  value       = azurerm_cdn_frontdoor_endpoint.main.id
}