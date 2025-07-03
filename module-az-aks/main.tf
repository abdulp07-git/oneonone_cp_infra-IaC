resource "azurerm_kubernetes_cluster" "k8s" {
  name                        = var.name
  location                    = var.location
  dns_prefix                  = var.name
  resource_group_name         = var.resourcegroup
  kubernetes_version          = var.aksversion
  sku_tier                            = var.sku
  private_dns_zone_id                 = "System"
  private_cluster_enabled             = true
  #private_cluster_public_fqdn_enabled = false
  
  web_app_routing{
    dns_zone_ids = [var.dnszone]
  }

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
    service_cidrs  = var.aks_svc_cidr
    dns_service_ip = var.aks_svc_dns_ip
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags

  lifecycle {
    ignore_changes = [
      default_node_pool[0].upgrade_settings,default_node_pool[0].node_count
    ]
  }
}