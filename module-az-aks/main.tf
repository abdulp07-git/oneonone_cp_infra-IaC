# ==========================================
# Azure Kubernetes Service (AKS) Module
# ==========================================
# This module creates a private AKS cluster with:
# - Private cluster configuration (no public API endpoint)
# - System-assigned managed identity for Azure resource access
# - Auto-scaling default node pool for general application workloads
# - Specialized CPU node pool for transcoding operations
# - User Defined Routing for outbound traffic through Azure Firewall
# - Integration with Azure Monitor (Prometheus, Log Analytics, Container Insights)
#
# Network Design:
# - All nodes deployed in a dedicated subnet within spoke VNet
# - Private DNS zone automatically created for API server
# - Outbound traffic routed through Azure Firewall via UDR
# - Service CIDR separate from VNet to avoid IP conflicts
#
# Usage in Hub-Spoke Architecture:
# - Deployed in each spoke environment (dev, uat)
# - API server accessible only from hub VNet and peered networks
# - Integrates with hub monitoring services (Prometheus/Grafana)
# ==========================================

# ==========================================
# Main AKS Cluster Configuration
# ==========================================
resource "azurerm_kubernetes_cluster" "k8s" {
  name                        = var.name
  location                    = var.location
  dns_prefix                  = var.name
  resource_group_name         = var.resourcegroup
  kubernetes_version          = var.aksversion
  sku_tier                            = var.sku
  private_dns_zone_id                 = "System"
  private_cluster_enabled             = true
  private_cluster_public_fqdn_enabled = false
  
  # ==========================================
  # Default Node Pool Configuration
  # ==========================================
  # General-purpose node pool for standard application workloads
  # Auto-scaling enabled to optimize costs and handle variable load
  default_node_pool {
    name                 = "defaultpool"
    orchestrator_version = var.aksversion 
    vm_size              = var.vmsize
    vnet_subnet_id       = var.subnetid
    auto_scaling_enabled = true
    node_count           = var.min_node_count
    min_count            = var.min_node_count
    max_count            = var.max_node_count
    tags                 = var.tags
  }

  # ==========================================
  # Network Profile Configuration
  # ==========================================
  network_profile {
    network_plugin = "azure"   # Azure CNI for direct VNet integration
    
    # User Defined Routing forces all egress through Azure Firewall
    # Critical for centralized outbound traffic control and logging

    outbound_type  = "userDefinedRouting"
    #outbound_type  = "loadBalancer"
    # Kubernetes service network configuration
    # Must not overlap with VNet CIDR or connected networks
    service_cidrs  = var.aks_svc_cidr
    dns_service_ip = var.aks_svc_dns_ip
  }

# ==========================================
  # Container Insights (OTEL) Configuration
  # ==========================================
  # Enables container logs and metrics collection via OTEL collector
  # Sends data to Log Analytics workspace for centralized logging
  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  # ==========================================
  # Prometheus Metrics Configuration
  # ==========================================
  # Configures which metrics annotations and labels are collected

  monitor_metrics {
    annotations_allowed = null
    labels_allowed      = null
  }

   # ==========================================
  # Managed Identity Configuration
  # ==========================================
  # System-assigned identity used for:
  # - ACR image pull authentication
  # - Network resource management
  # - Monitoring data submission

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags

  # ==========================================
  # Lifecycle Management
  # ==========================================
  # Prevents Terraform from forcing node pool recreation on certain changes
  # This avoids unnecessary disruption to running workloads

    lifecycle {
    ignore_changes = [
      default_node_pool[0].upgrade_settings,
      default_node_pool[0].node_count,
      # Add these to prevent node pool rotation requirement
      default_node_pool[0].vm_size,
      default_node_pool[0].vnet_subnet_id,
      default_node_pool[0].zones,
      default_node_pool[0].os_disk_size_gb,
      default_node_pool[0].os_disk_type,
      default_node_pool[0].max_pods,
      default_node_pool[0].kubelet_disk_type
    ]
  }
}




# ==========================================
# CPU-Intensive Node Pool (Transcoding)
# ==========================================
# Specialized node pool for high-CPU workloads such as video transcoding
# 
# Key Features:
# - Uses F-series VMs optimized for compute-intensive tasks
# - Starts at 0 nodes to minimize costs when idle
# - Node taints prevent general workloads from scheduling here
# - Node labels enable targeted workload placement
# - Auto-scales based on transcoding job demand
#
# Usage:
# Pods must tolerate the taint: workload=high-cpu:NoSchedule
# And use node selector: workload=high-cpu or purpose=transcoding

resource "azurerm_kubernetes_cluster_node_pool" "transcoding" {
  name                  = "transcoding"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.k8s.id
  vm_size               = var.cpu_vmsize
  vnet_subnet_id        = var.subnetid
  orchestrator_version  = var.aksversion
  
# Auto-scaling configuration
# Starts at 0 nodes, scales up when transcoding pods are scheduled

  auto_scaling_enabled = true
  node_count           = var.cpu_nodcount  # Initial count - no nodes until needed
  min_count            = var.cpu_minnode  # Allow scaling down to zero
  max_count            = var.cpu_maxnode  # Adjust based on your needs
  
# Node taints for workload isolation
# Only pods with matching tolerations can schedule on these nodes
  node_taints = [
    "workload=high-cpu:NoSchedule"
  ]
  
  # Optional: Node labels for easier targeting
  node_labels = {
    "workload" = "high-cpu"
    "purpose"  = "transcoding"
  }
  
  tags = var.tags

# Prevent Terraform from forcing recreation when autoscaler changes count
  lifecycle {
    ignore_changes = [
      node_count
    ]
  }
}

# ==========================================
# Prometheus Data Collection Rule Association
# ==========================================
# Links the AKS cluster to the Prometheus Data Collection Rule
# Enables metrics collection from:
# - Kubernetes infrastructure (nodes, pods, containers)
# - Application metrics exposed via Prometheus format
# - System metrics (CPU, memory, network, disk)
#
# Metrics are sent to Azure Monitor workspace and visualized in Grafana

resource "azurerm_monitor_data_collection_rule_association" "prometheus_aks" {
  name                    = "${var.name}-prometheus-dcra"
  target_resource_id      = azurerm_kubernetes_cluster.k8s.id
  data_collection_rule_id = var.data_collection_rule_id
  description             = "Association between AKS cluster and Prometheus DCR"
}