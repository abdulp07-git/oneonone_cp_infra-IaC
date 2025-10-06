# Azure Monitor Workspace for Prometheus
resource "azurerm_monitor_workspace" "prometheus" {
  name                = "${var.name}-prometheus"
  resource_group_name = var.resourcegroup
  location            = var.location
  tags                = var.tags
}

# Azure Managed Grafana
resource "azurerm_dashboard_grafana" "grafana" {
  name                              = "${var.name}-grafana"
  resource_group_name               = var.resourcegroup
  location                          = var.location
  api_key_enabled                   = true
  deterministic_outbound_ip_enabled = false
  public_network_access_enabled     = true
  grafana_major_version             = "11"
  
  identity {
    type = "SystemAssigned"
  }

  azure_monitor_workspace_integrations {
    resource_id = azurerm_monitor_workspace.prometheus.id
  }

  tags = var.tags
}



resource "azurerm_private_endpoint" "grafana" {
  name                = "${var.name}-grafana-pe"
  location            = var.location
  resource_group_name = var.resourcegroup
  subnet_id           = var.subnet  # Subnet in hub VNet
  
  private_service_connection {
    name                           = "grafana-private-connection"
    private_connection_resource_id = azurerm_dashboard_grafana.grafana.id
    is_manual_connection           = false
    subresource_names              = ["grafana"]
  }
  
  private_dns_zone_group {
    name                 = "grafana-dns-zone-group"
    private_dns_zone_ids = [var.pvtdnszoneid]
  }
}






# Log Analytics Workspace (required for Container Insights)
resource "azurerm_log_analytics_workspace" "aks" {
  name                = "${var.name}-logs"
  location            = var.location
  resource_group_name = var.resourcegroup
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}


# Data Collection Endpoint
resource "azurerm_monitor_data_collection_endpoint" "prometheus" {
  name                          = "${var.name}-prometheus-dce"
  resource_group_name           = var.resourcegroup
  location                      = var.location
  public_network_access_enabled = true
  description                   = "Data Collection Endpoint for Prometheus metrics"
  tags                          = var.tags
}


# Data Collection Rule for Prometheus
resource "azurerm_monitor_data_collection_rule" "prometheus" {
  name                        = "${var.name}-prometheus-dcr"
  resource_group_name         = var.resourcegroup
  location                    = var.location
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.prometheus.id

  destinations {
    monitor_account {
      monitor_account_id = azurerm_monitor_workspace.prometheus.id
      name              = "MonitoringAccount1"
    }
  }

  data_flow {
    streams      = ["Microsoft-PrometheusMetrics"]
    destinations = ["MonitoringAccount1"]
  }

  data_sources {
    prometheus_forwarder {
      streams = ["Microsoft-PrometheusMetrics"]
      name    = "PrometheusDataSource"
    }
  }

  description = "Data Collection Rule for Prometheus metrics from AKS"
  tags        = var.tags
}


# resource "azurerm_application_insights" "aks" {
#   name                = "${var.name}-app-insights"
#   location            = var.location
#   resource_group_name = var.resourcegroup
#   application_type    = "web"
#   workspace_id        = azurerm_log_analytics_workspace.aks.id
#   tags                = var.tags
# }