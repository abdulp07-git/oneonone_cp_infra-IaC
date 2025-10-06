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

  network_profile {
    network_plugin = "azure"
    outbound_type  = "userDefinedRouting"
    #outbound_type  = "loadBalancer"
    service_cidrs  = var.aks_svc_cidr
    dns_service_ip = var.aks_svc_dns_ip
  }

  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  monitor_metrics {
    annotations_allowed = null
    labels_allowed      = null
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags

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




# Additional node pool for transcoding workloads
resource "azurerm_kubernetes_cluster_node_pool" "transcoding" {
  name                  = "transcoding"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.k8s.id
  vm_size               = var.cpu_vmsize
  vnet_subnet_id        = var.subnetid
  orchestrator_version  = var.aksversion
  
  # Auto-scaling configuration - starts at 0, scales up when needed
  auto_scaling_enabled = true
  node_count           = var.cpu_nodcount  # Initial count - no nodes until needed
  min_count            = var.cpu_minnode  # Allow scaling down to zero
  max_count            = var.cpu_maxnode  # Adjust based on your needs
  
  # Node taints for workload isolation
  node_taints = [
    "workload=high-cpu:NoSchedule"
  ]
  
  # Optional: Node labels for easier targeting
  node_labels = {
    "workload" = "high-cpu"
    "purpose"  = "transcoding"
  }
  
  tags = var.tags

  lifecycle {
    ignore_changes = [
      node_count
    ]
  }
}




resource "azurerm_monitor_data_collection_rule_association" "prometheus_aks" {
  name                    = "${var.name}-prometheus-dcra"
  target_resource_id      = azurerm_kubernetes_cluster.k8s.id
  data_collection_rule_id = var.data_collection_rule_id
  description             = "Association between AKS cluster and Prometheus DCR"
}