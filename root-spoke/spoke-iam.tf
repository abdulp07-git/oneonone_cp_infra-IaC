
# Acrpull roll assignment for AKS to acr
module "spoke_aks_acr_pull_role" {
    source             = "../module-az-role-assignment"
    scope_id           = local.hub_config.acr["${local.env}"]
    object_id          = module.spoke_aks.kubelet-identity
    role               = "AcrPull"
}

# Role assignment for bastion VM identity to AKS as admin
module "vm_aks_admin_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_aks.aks_id
    object_id          = local.hub_config.hubbastionvmid
    role               = "Azure Kubernetes Service Cluster Admin Role"
}

# Network Contributor role assignment for AKS
module "spoke_aks_network_contributor" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_subnet.subnet_out["aks-subnet"].id
    object_id          = module.spoke_aks.principal_id
    role               = "Network Contributor"
}

# Cluster Admin Role assignment for VMSS to AKS
module "vmss_aks_admin_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_aks.aks_id
    object_id          = "d646c287-cd55-4459-9584-5e8cfe833c77" //VMSS identity ID
    role               = "Azure Kubernetes Service Cluster Admin Role"
}

#Monitoring Metrics Publisher role assignment for prometheus to AKS
module "aks_prometheus_publisher_role" {
  source               = "../module-az-role-assignment"
  scope_id             = local.hub_config.prometheus_workspace_id  # Your Prometheus workspace
  object_id            = module.spoke_aks.principal_id  # AKS managed identity
  role                 = "Monitoring Metrics Publisher"
}

# Log Analytics Contributor role log analytics to AKS
module "aks_log_analytics_contributor_role" {
  source               = "../module-az-role-assignment"
  scope_id             = local.hub_config.log_analytics_workspace_id  # Your Log Analytics workspace  
  object_id            = module.spoke_aks.principal_id  # AKS managed identity
  role                 = "Log Analytics Contributor"
}