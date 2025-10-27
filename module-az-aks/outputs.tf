# ==========================================
# AKS Cluster Outputs
# ==========================================
# These outputs provide critical information needed by other modules
# for DNS configuration, RBAC assignments, and monitoring integration

# ==========================================
# Private DNS Zone Name Extraction
# ==========================================
# The AKS private cluster creates a private DNS zone automatically
# This logic extracts the zone name from the private FQDN for DNS linking
# 
# Example transformation:
# Input:  abc123.privatelink.centralindia.azmk8s.io
# Output: privatelink.centralindia.azmk8s.io
#
# This output is used to:
# - Link the DNS zone to hub VNet (for bastion access)
# - Link the DNS zone to VMSS VNet (for CI/CD access)
# - Enable kubectl access from management resources

output "dnszonename" {
  value = local.dnszonenameout
}


# ==========================================
# Node Resource Group
# ==========================================
# AKS automatically creates a managed resource group for cluster resources
# (VMs, disks, NICs, load balancers, etc.)
#
# This output is used to:
# - Create DNS zone links in the managed resource group
# - Grant permissions for cluster operations

output "noderg" {
  value = azurerm_kubernetes_cluster.k8s.node_resource_group
}

locals {

  # Get the full private FQDN from AKS
    privatefqdn    = azurerm_kubernetes_cluster.k8s.private_fqdn

  # Split FQDN by dots into array
  # Example: ["abc123", "privatelink", "centralindia", "azmk8s", "io"]
    splitdots      = split(".", local.privatefqdn)

  # Remove the first element (cluster identifier) and take last 5 elements
  # This gives us the DNS zone name: privatelink.centralindia.azmk8s.io

    removeprefix   = slice(local.splitdots, length(local.splitdots) - 5, length(local.splitdots))
  # Join back with dots to form the DNS zone name
    dnszonenameout = join(".", local.removeprefix)
}


# ==========================================
# Kubelet Managed Identity
# ==========================================
# The kubelet identity is used by nodes to:
# - Pull images from Azure Container Registry
# - Access other Azure resources as configured
#
# This output is used to:
# - Grant AcrPull role to the ACR
# - Configure access to Key Vault or other services

output "kubelet-identity" {
  value = azurerm_kubernetes_cluster.k8s.kubelet_identity[0].object_id
}

# ==========================================
# AKS Cluster Resource ID
# ==========================================
# Full Azure resource ID for the AKS cluster
#
# This output is used to:
# - Assign RBAC roles (Cluster Admin, Monitoring Reader)
# - Link monitoring resources (Prometheus DCR association)
# - Configure network policies and permissions

output "aks_id" {
  value = azurerm_kubernetes_cluster.k8s.id
}


# ==========================================
# AKS System Managed Identity
# ==========================================
# The cluster's system-assigned managed identity is used for:
# - Managing node pools and load balancers
# - Network operations (route table updates, subnet joins)
# - Publishing monitoring metrics to Azure Monitor
#
# This output is used to:
# - Grant Network Contributor role to the AKS subnet
# - Grant Monitoring Metrics Publisher role to Prometheus workspace
# - Grant Log Analytics Contributor role for container insights
output "principal_id" {
  value = azurerm_kubernetes_cluster.k8s.identity[0].principal_id
}
