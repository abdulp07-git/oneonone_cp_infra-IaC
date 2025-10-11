# ==========================================
# Monitoring Stack Outputs
# ==========================================
# These outputs provide resource IDs and endpoints needed by:
# - AKS modules for metrics collection integration
# - RBAC modules for permission assignments
# - Application Gateway for Grafana access
# - Spoke environments for centralized monitoring

# ==========================================
# Prometheus Workspace ID
# ==========================================

output "prometheus_workspace_id" {
  description = <<-EOT
    Azure Monitor workspace (Prometheus) resource ID.
    
    Used by:
    - RBAC module: Grant "Monitoring Reader" role to Grafana identity
    - RBAC module: Grant "Monitoring Metrics Publisher" role to AKS identity
    - Data Collection Rule: Destination for collected metrics
    - Grafana: Automatic datasource integration
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Monitor/accounts/{name}
  EOT
  value = azurerm_monitor_workspace.prometheus.id
}

# ==========================================
# Grafana Endpoint URL
# ==========================================

output "grafana_endpoint" {
  description = <<-EOT
    Public endpoint URL for Azure Managed Grafana instance.
    Format: https://<grafana-name>-<random>.grafana.azure.com
    
    Used by:
    - Application Gateway: Backend pool configuration for public access
    - DNS configuration: CNAME records for custom domain
    - Users: Direct access to Grafana dashboards
    - CI/CD pipelines: Dashboard provisioning and API access
    
    Access through Application Gateway provides:
    - Custom domain (e.g., grafana-dev.domain.com)
    - WAF protection
    - SSL termination
    - Authentication integration
  EOT
  value = azurerm_dashboard_grafana.grafana.endpoint
}

# ==========================================
# Grafana Resource ID
# ==========================================
output "grafana_id" {
  description = <<-EOT
    Azure resource ID of the Managed Grafana instance.
    
    Used by:
    - Private endpoint: Target resource for private connectivity
    - RBAC assignments: Granting Grafana admin/viewer roles
    - Azure Policy: Compliance and governance
    - Diagnostic settings: Audit logs and metrics collection
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Dashboard/grafana/{name}
  EOT
  value = azurerm_dashboard_grafana.grafana.id
}

# ==========================================
# Log Analytics Workspace ID
# ==========================================
output "log_analytics_workspace_id" {
  description = <<-EOT
    Log Analytics workspace resource ID.
    
    Used by:
    - AKS module: Container Insights (OTEL) integration
    - RBAC module: Grant "Log Analytics Contributor" role to AKS identity
    - Diagnostic settings: Central destination for Azure service logs
    - Azure Monitor alerts: Log-based alerting rules
    - Grafana: Log datasource for KQL queries
    
    Integration with AKS:
    - Container logs collected via OTEL collector
    - Performance metrics (CPU, memory, network)
    - Cluster diagnostic logs
    - Application logs from pods
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.OperationalInsights/workspaces/{name}
  EOT
  value = azurerm_log_analytics_workspace.aks.id
}

# ==========================================
# Grafana Managed Identity Principal ID
# ==========================================
output "grafana_monitoring_principle_id" {
  description = <<-EOT
    Principal ID of Grafana's system-assigned managed identity.
    
    Used by:
    - RBAC module: Grant "Monitoring Reader" on Prometheus workspace
    - RBAC module: Grant "Monitoring Reader" on AKS clusters (each spoke)
    - Allows Grafana to query metrics without storing credentials
    
    Required Permissions:
    - Monitoring Reader on Azure Monitor workspace (Prometheus)
    - Monitoring Reader on all AKS clusters (dev, uat, prod)
    - These roles allow Grafana to read and visualize metrics
    
    Security Model:
    - Managed identity (no password/key management)
    - Least privilege access (read-only monitoring data)
    - Automatic credential rotation by Azure
  EOT
  value = azurerm_dashboard_grafana.grafana.identity[0].principal_id
}

output "data_collection_rule_id" {
  description = <<-EOT
    Data Collection Rule resource ID for Prometheus metrics.
    
    Used by:
    - AKS module: Creates DCR Association for each cluster
    - Links AKS cluster to this rule for metrics collection
    
    Data Collection Flow:
    1. AKS cluster associated with this DCR
    2. Managed Prometheus in AKS scrapes pod metrics
    3. Metrics forwarded to Data Collection Endpoint
    4. DCR routes metrics to Azure Monitor workspace
    5. Grafana queries workspace for visualization
    
    DCR Configuration:
    - Source: Prometheus forwarder (in AKS)
    - Stream: Microsoft-PrometheusMetrics
    - Destination: Azure Monitor workspace
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Insights/dataCollectionRules/{name}
  EOT
  value = azurerm_monitor_data_collection_rule.prometheus.id
}

# Note: Application Insights output removed as it's no longer used.
# The infrastructure now uses OTEL collector → Jaeger → Grafana
# for application observability and distributed tracing.