# ==========================================
# WAF Policy Outputs
# ==========================================
# These outputs provide essential WAF policy information for
# Application Gateway integration and monitoring

# ==========================================
# WAF Policy Resource ID
# ==========================================

output "waf-policy-id" {
  description = <<-EOT
    Azure resource ID of the WAF policy.
    
    Used by:
    - module-az-application-gateway: Attaches policy to gateway
    - Enables WAF protection for all inbound traffic
    - Links custom and managed rules to Application Gateway
    
    Integration:
    - Application Gateway references this ID in firewall_policy_id
    - All traffic through gateway is inspected by this policy
    - Rules evaluated in priority order (custom then managed)
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/ApplicationGatewayWebApplicationFirewallPolicies/{name}
    
    Policy contains:
    - 7 active custom rules (priorities 10-40)
    - 5 disabled custom rules (priorities 50-75, can be enabled)
    - OWASP Core Rule Set 3.2
    - Microsoft Bot Manager Rule Set 1.1
    - 5 exclusions for false positive prevention
  EOT
  value = azurerm_web_application_firewall_policy.waf_policy.id
}

output "waf-policy-name" {
  description = <<-EOT
    Name of the WAF policy.
    
    Used for:
    - Azure portal navigation and management
    - Monitoring and log analytics queries
    - Diagnostic settings configuration
    - Policy updates and rule modifications
    
    WAF Monitoring:
    - View blocked requests in Application Gateway logs
    - Query WAF logs for security analysis
    - Create alerts for suspicious patterns
    - Dashboard for security metrics
    
    Log Analytics Queries:
    - AzureDiagnostics | where Category == "ApplicationGatewayFirewallLog"
    - Filter by ruleSetType_s, ruleId_s, action_s
    - Analyze attack patterns and false positives
  EOT
  value = azurerm_web_application_firewall_policy.waf_policy.name
}