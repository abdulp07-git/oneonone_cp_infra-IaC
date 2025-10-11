# ==========================================
# Monitoring Stack Configuration Variables
# ==========================================
# This module creates a comprehensive observability solution with:
# - Azure Monitor Workspace (Managed Prometheus) for metrics collection
# - Azure Managed Grafana for visualization and dashboards
# - Log Analytics Workspace for centralized logging
# - Data Collection Endpoint and Rules for Prometheus integration
# - Private endpoint for secure Grafana access
#
# Monitoring Architecture:
# - Prometheus collects infrastructure metrics from AKS (CPU, memory, pods)
# - OTEL collector in AKS sends logs/traces to Jaeger on Bastion VM
# - Jaeger configured as Grafana datasource for distributed tracing
# - Grafana visualizes both Prometheus metrics and Jaeger traces
# - Log Analytics stores container logs and diagnostic data
#
# Deployed in Hub:
# - Centralized monitoring for all spoke environments
# - Single Grafana instance with multiple datasources
# - Cross-environment visibility and correlation
# ==========================================
variable "name" {
  description = <<-EOT
    Base name for monitoring resources.
    
    Used to construct names for:
    - Prometheus workspace: <name>-prometheus
    - Grafana instance: <name>-grafana
    - Log Analytics: <name>-logs
    - Data Collection Endpoint: <name>-prometheus-dce
    - Data Collection Rule: <name>-prometheus-dcr
    
    Example: "jc-dev" creates "jc-dev-prometheus", "jc-dev-grafana", etc.
  EOT
  type = string
}

variable "resourcegroup" {
  description = "Hub resource group name where all monitoring resources will be deployed"
  type = string
}

variable "location" {
  description = "Azure region for monitoring resources. Should match hub resource group location"
  type = string
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type        = map(string)
  default     = {}
}

variable "pvtdnszoneid" {
  description = <<-EOT
    Private DNS zone ID for Grafana private endpoint.
    Zone name: privatelink.grafana.azure.com
    
    Created in hub for centralized DNS management.
    Resolves Grafana URL to private endpoint IP for secure access.
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/privateDnsZones/privatelink.grafana.azure.com
  EOT
  type = string
}

variable "subnet" {
  description = <<-EOT
    Subnet ID where Grafana private endpoint will be created.
    
    Should be a shared services subnet in hub VNet.
    
    Requirements:
    - Private endpoint network policies disabled
    - Connectivity to resources needing Grafana access
    - Part of hub VNet for centralized management access
  EOT
  type = string
}