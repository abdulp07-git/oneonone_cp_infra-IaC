output "hub_rg_name" {
  value = module.hub_rg.hub_rg_name
}

output "application_gateway_public_ip" {
  value = module.app_gateway.gateway_ip
}
