# ==========================================
# Monitoring and Observability Module
# ==========================================
# This module creates a complete observability stack for the hub-spoke architecture.
#
# Components:
# 1. Azure Monitor Workspace (Managed Prometheus)
#    - Collects metrics from AKS clusters in all spokes
#    - Stores time-series metrics data
#    - Provides PromQL query interface
#
# 2. Azure Managed Grafana
#    - Central visualization platform
#    - Integrates with Prometheus for infrastructure metrics
#    - Integrates with Jaeger for distributed tracing
#    - Provides pre-built and custom dashboards
#
# 3. Log Analytics Workspace
#    - Centralized logging for container insights
#    - OTEL collector sends logs here from AKS
#    - Retention and query capabilities via KQL
#
# 4. Data Collection Infrastructure
#    - Data Collection Endpoint (DCE) for secure ingestion
#    - Data Collection Rule (DCR) defines what metrics to collect
#    - Associated with each AKS cluster
#
# Observability Flow:
# AKS Infrastructure → Prometheus → Grafana (Infrastructure Dashboards)
# AKS Services → OTEL Collector → Jaeger (Bastion VM) → Grafana (Trace Visualization)
# Container Logs → Log Analytics → Grafana (Log Queries)
#
# Access Model:
# - Grafana accessed via Application Gateway (HTTPS with authentication)
# - Private endpoint ensures secure connectivity within VNet
# - RBAC controls who can view/edit dashboards
# ==========================================

# ==========================================
# Azure Monitor Workspace (Managed Prometheus)
# ==========================================
# Managed Prometheus service that:
# - Collects metrics from AKS clusters via Data Collection Rules
# - Stores metrics in time-series database
# - Provides PromQL query interface for Grafana
# - Handles scaling, updates, and maintenance automatically
#
# Metrics Collected:
# - Kubernetes infrastructure: nodes, pods, containers
# - Resource utilization: CPU, memory, network, disk
# - Application metrics: custom Prometheus metrics from apps
# - Cluster health: component status, events
resource "azurerm_monitor_workspace" "prometheus" {
  name                = "${var.name}-prometheus"
  resource_group_name = var.resourcegroup
  location            = var.location
  tags                = var.tags
}

# ==========================================
# Azure Managed Grafana
# ==========================================
# Fully managed Grafana service with:
# - API key support for programmatic access
# - System-assigned managed identity for Azure resource access
# - Public network access for Application Gateway integration
# - Automatic Azure Monitor integration
# - Grafana version 11 (latest major version)
#
# Integration Points:
# - Prometheus: Infrastructure metrics and dashboards
# - Jaeger: Distributed tracing visualization
# - Log Analytics: Log queries and analysis
# - Azure AD: Authentication and RBAC
resource "azurerm_dashboard_grafana" "grafana" {
  name                              = "${var.name}-grafana"
  resource_group_name               = var.resourcegroup
  location                          = var.location
  api_key_enabled                   = true
  deterministic_outbound_ip_enabled = false
  public_network_access_enabled     = true
  grafana_major_version             = "11"
  
  # ==========================================
  # Managed Identity for Azure Integrations
  # ==========================================
  # System-assigned identity used to:
  # - Read metrics from Azure Monitor (Prometheus workspace)
  # - Query Log Analytics workspaces
  # - Access Azure resources without credential storage
  #
  # Required role assignments:
  # - Monitoring Reader on Prometheus workspace
  # - Monitoring Reader on AKS clusters
  identity {
    type = "SystemAssigned"
  }
  # ==========================================
  # Automatic Prometheus Integration
  # ==========================================
  # Configures Grafana to use Azure Monitor workspace as datasource
  # No manual datasource configuration needed
  # Prometheus metrics immediately available in Grafana
  azure_monitor_workspace_integrations {
    resource_id = azurerm_monitor_workspace.prometheus.id
  }

  tags = var.tags
}

# ==========================================
# Grafana Private Endpoint
# ==========================================
# Creates private endpoint for secure Grafana access within VNet
#
# Purpose:
# - Ensures Grafana traffic stays within Azure backbone
# - Enables access from hub VNet (Bastion VM, other resources)
# - Integrates with Application Gateway for authenticated external access
# - Private DNS resolution for grafana.azure.com domain
#
# Access Flow:
# User → App Gateway → Private Endpoint → Grafana
# Internal Users → VNet → Private Endpoint → Grafana

resource "azurerm_private_endpoint" "grafana" {
  name                = "${var.name}-grafana-pe"
  location            = var.location
  resource_group_name = var.resourcegroup
  subnet_id           = var.subnet  # Subnet in hub VNet

  # ==========================================
  # Private Service Connection
  # ==========================================
  # Connects to Grafana subresource endpoint
  # Automatic approval (same subscription)
  private_service_connection {
    name                           = "grafana-private-connection"
    private_connection_resource_id = azurerm_dashboard_grafana.grafana.id
    is_manual_connection           = false
    subresource_names              = ["grafana"]
  }
  
  # ==========================================
  # Private DNS Integration
  # ==========================================
  # Creates A record in private DNS zone:
  # <grafana-name>.grafana.azure.com → private IP
  #
  # Enables seamless name resolution within VNet
  # No changes needed in application configuration
  private_dns_zone_group {
    name                 = "grafana-dns-zone-group"
    private_dns_zone_ids = [var.pvtdnszoneid]
  }
}


# ==========================================
# Log Analytics Workspace
# ==========================================
# Centralized logging workspace for:
# - Container Insights from AKS clusters
# - OTEL collector logs from applications
# - Diagnostic logs from Azure services
# - Custom logs from applications
#
# Data Retention:
# - 30 days of logs stored
# - Configurable retention for compliance needs
# - Pay-per-GB pricing model
#
# Query Interface:
# - KQL (Kusto Query Language) for log analysis
# - Integration with Grafana for log visualization
# - Azure Monitor alerts based on log queries
resource "azurerm_log_analytics_workspace" "aks" {
  name                = "${var.name}-logs"
  location            = var.location
  resource_group_name = var.resourcegroup
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}


# ==========================================
# Data Collection Endpoint
# ==========================================
# Secure endpoint for metrics ingestion from AKS clusters
#
# Purpose:
# - Provides ingestion endpoint for Prometheus metrics
# - Public network access enabled for AKS connectivity
# - Data flows from AKS → DCE → Azure Monitor workspace
# - Handles authentication and authorization
#
# Security:
# - Uses managed identity for authentication
# - Encrypted data transmission (HTTPS)
# - RBAC controls what can send metrics
resource "azurerm_monitor_data_collection_endpoint" "prometheus" {
  name                          = "${var.name}-prometheus-dce"
  resource_group_name           = var.resourcegroup
  location                      = var.location
  public_network_access_enabled = true
  description                   = "Data Collection Endpoint for Prometheus metrics"
  tags                          = var.tags
}


# ==========================================
# Data Collection Rule
# ==========================================
# Defines what metrics to collect and where to send them
#
# Configuration:
# - Source: Prometheus forwarder in AKS
# - Destination: Azure Monitor workspace
# - Metrics stream: Microsoft-PrometheusMetrics
#
# How it works:
# 1. DCR associated with AKS cluster
# 2. AKS managed Prometheus collects metrics from pods
# 3. Metrics forwarded to DCE
# 4. DCE routes to Monitor workspace based on DCR
# 5. Grafana queries workspace for visualization
resource "azurerm_monitor_data_collection_rule" "prometheus" {
  name                        = "${var.name}-prometheus-dcr"
  resource_group_name         = var.resourcegroup
  location                    = var.location
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.prometheus.id

# ==========================================
  # Destination Configuration
  # ==========================================
  # Specifies where collected metrics should be sent
  # Monitor account = Azure Monitor workspace (Prometheus)
  destinations {
    monitor_account {
      monitor_account_id = azurerm_monitor_workspace.prometheus.id
      name              = "MonitoringAccount1"
    }
  }

  # ==========================================
  # Data Flow Configuration
  # ==========================================
  # Routes Prometheus metrics stream to the monitor account
  # All Microsoft-PrometheusMetrics go to MonitoringAccount1
  data_flow {
    streams      = ["Microsoft-PrometheusMetrics"]
    destinations = ["MonitoringAccount1"]
  }

  # ==========================================
  # Data Source Configuration
  # ==========================================
  # Defines the Prometheus forwarder as source
  # This is the component in AKS that scrapes and forwards metrics
  data_sources {
    prometheus_forwarder {
      streams = ["Microsoft-PrometheusMetrics"]
      name    = "PrometheusDataSource"
    }
  }

  description = "Data Collection Rule for Prometheus metrics from AKS"
  tags        = var.tags
}




# Note: Application Insights was previously used but has been removed
# in favor of the OTEL collector → Jaeger → Grafana architecture
# for distributed tracing and application observability.


# resource "azurerm_application_insights" "aks" {
#   name                = "${var.name}-app-insights"
#   location            = var.location
#   resource_group_name = var.resourcegroup
#   application_type    = "web"
#   workspace_id        = azurerm_log_analytics_workspace.aks.id
#   tags                = var.tags
# }