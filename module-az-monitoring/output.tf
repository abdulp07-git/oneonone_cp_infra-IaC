output "prometheus_workspace_id" {
  value = azurerm_monitor_workspace.prometheus.id
}

# output "insights_id" {
#   value = azurerm_application_insights.aks.id
# }

output "grafana_endpoint" {
  value = azurerm_dashboard_grafana.grafana.endpoint
}

output "grafana_id" {
  value = azurerm_dashboard_grafana.grafana.id
}

output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.aks.id
}


output "grafana_monitoring_principle_id" {
  value = azurerm_dashboard_grafana.grafana.identity[0].principal_id
}

output "data_collection_rule_id" {
  value = azurerm_monitor_data_collection_rule.prometheus.id
}