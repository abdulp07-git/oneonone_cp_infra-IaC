

output "frontdoor_profile_id" {
  description = "The ID of the Front Door profile"
  value       = azurerm_cdn_frontdoor_profile.main.id
}

output "frontdoor_endpoint_id" {
  description = "The ID of the Front Door endpoint"
  value       = azurerm_cdn_frontdoor_endpoint.main.id
}

# output "origin_group_id" {
#   description = "The ID of the origin group"
#   value       = azurerm_cdn_frontdoor_origin_group.main.id
# }




# output "frontdoor_profile_name" {
#   description = "The name of the Front Door profile"
#   value       = azurerm_cdn_frontdoor_profile.main.name
# }

# output "frontdoor_endpoint_name" {
#   description = "The name of the Front Door endpoint"
#   value       = azurerm_cdn_frontdoor_endpoint.main.name
# }



# output "frontdoor_endpoint_hostname" {
#   description = "The hostname of the Front Door endpoint"
#   value       = azurerm_cdn_frontdoor_endpoint.main.host_name
# }

# output "frontdoor_endpoint_url" {
#   description = "The complete URL of the Front Door endpoint"
#   value       = "https://${azurerm_cdn_frontdoor_endpoint.main.host_name}"
# }



# output "origin_id" {
#   description = "The ID of the origin"
#   value       = azurerm_cdn_frontdoor_origin.main.id
# }

# output "static_assets_route_id" {
#   description = "The ID of the static assets route"
#   value       = azurerm_cdn_frontdoor_route.static_assets.id
# }