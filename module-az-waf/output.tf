output "waf-policy-id" {
  value = azurerm_web_application_firewall_policy.waf_policy.id
}

output "waf-policy-name" {
  value = azurerm_web_application_firewall_policy.waf_policy.name
}