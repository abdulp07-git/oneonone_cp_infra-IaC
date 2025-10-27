# ==========================================
# Virtual Network Module
# ==========================================
# This module creates an Azure Virtual Network (VNet), which is the fundamental
# building block for network isolation and connectivity in Azure.
#
# VNet Characteristics:
# - Provides network isolation boundary in Azure
# - Spans all availability zones in a region
# - Supports private IP addressing (RFC 1918)
# - Enables communication between Azure resources
# - Can be connected to on-premises networks
#
# Hub-Spoke Architecture:
# This infrastructure uses three types of VNets:
#
# 1. Hub VNet (10.55.0.0/16):
#    - Central connectivity point
#    - Shared services: Firewall, VPN Gateway, Bastion, APIM
#    - Monitoring: Prometheus, Grafana, Log Analytics
#    - Connects to all spoke VNets via peering
#
# 2. Spoke VNets (10.56.0.0/16, 10.57.0.0/16):
#    - Environment-specific workloads
#    - Dev: AKS, PostgreSQL, RabbitMQ, MongoDB, Storage
#    - UAT: AKS, PostgreSQL, RabbitMQ, MongoDB, Storage
#    - Each spoke is isolated from other spokes
#    - Communication with hub via VNet peering
#
# 3. Common VNet (10.75.0.0/16):
#    - Shared infrastructure services
#    - SonarQube, HashiCorp Vault, VM templates
#    - Terraform state storage
#    - Peered with hub and all spokes
#
# Network Connectivity:
# - Hub ↔ Spoke: VNet peering (bilateral)
# - Spoke ↔ Spoke: Via hub (no direct peering)
# - Spoke ↔ Common: Direct VNet peering
# - Hub ↔ On-Premises: Site-to-Site VPN
#
# Security Features:
# - Network Security Groups (NSGs) control traffic
# - Route tables for custom routing
# - Azure Firewall for egress filtering
# - Private endpoints for PaaS services
# - Private DNS zones for name resolution
#
# After VNet Creation:
# 1. Create subnets (module-az-subnet)
# 2. Establish VNet peering (module-az-peering)
# 3. Configure DNS zone links (module-az-dns-zone-link)
# 4. Deploy resources into subnets
# ==========================================

resource "azurerm_virtual_network" "vnet" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup
  address_space       = var.cidr
  tags = var.tags
}