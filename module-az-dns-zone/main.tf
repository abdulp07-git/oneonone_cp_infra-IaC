
# ==========================================
# Azure Private DNS Zone Resource
# ==========================================
# This module creates a Private DNS Zone for internal name resolution
# within Azure Virtual Networks.
#
# Architecture Context:
# Private DNS zones enable resources in VNets to resolve private endpoints
# and internal services without accessing public DNS.
#
# DNS Resolution Architecture:
#
# Traditional (Public DNS):
# VM → Azure DNS → Public DNS → Public IP → Public Endpoint
# Problem: Traffic goes to internet even for Azure services
#
# With Private DNS + Private Endpoint:
# VM → Azure DNS → Private DNS Zone → Private IP → Private Endpoint
# Benefit: Traffic stays on Azure backbone, faster and more secure
#
# Name Resolution Flow:
# ┌─────────────────────────────────────────────────────────┐
# │                  Virtual Network                         │
# │  ┌────────┐                                              │
# │  │   VM   │ Queries: storage.blob.core.windows.net     │
# │  └────┬───┘                                              │
# │       │                                                   │
# │       ▼                                                   │
# │  ┌─────────────────┐                                    │
# │  │ Azure DNS       │ (168.63.129.16)                    │
# │  │ Resolver        │                                    │
# │  └────┬────────────┘                                    │
# └───────┼──────────────────────────────────────────────────┘
#         │
#         ▼
#    Is Private DNS Zone linked to this VNet?
#         │
#    ┌────┴────┐
#    │   Yes   │
#    └────┬────┘
#         │
#         ▼
# ┌──────────────────────────────────────┐
# │  Private DNS Zone                     │
# │  privatelink.blob.core.windows.net    │
# │                                        │
# │  A Record:                             │
# │  storage.privatelink.blob...          │
# │    → 10.56.48.5 (private IP)          │
# └──────────────────────────────────────┘
#         │
#         ▼
#    Returns: 10.56.48.5
#         │
#         ▼
#    VM connects to private endpoint
#
# Private Endpoint DNS Integration:
#
# When you create a private endpoint for Azure services:
# 1. Private endpoint created in VNet (gets private IP)
# 2. Private DNS zone associated with endpoint
# 3. Azure automatically creates DNS records:
#
# Example (Storage Account "mystorageacct"):
#
# Public DNS (before private endpoint):
# mystorageacct.blob.core.windows.net → 52.x.x.x (public IP)
#
# Private DNS (after private endpoint):
# mystorageacct.blob.core.windows.net → CNAME →
# mystorageacct.privatelink.blob.core.windows.net → 10.56.48.5
#
# Split-horizon DNS:
# - Internal queries (from VNet): Resolve to private IP
# - External queries (from internet): Resolve to public IP (if enabled)
#
# DNS Zone Lifecycle:
#
# 1. Create Private DNS Zone (this module):
#    - Defines DNS namespace
#    - No records initially (except SOA, NS)
#    - Not linked to any VNet yet
#
# 2. Link to VNets (module-az-dns-zone-link):
#    - Associates zone with VNet
#    - Enables name resolution in VNet
#    - Can link to multiple VNets
#
# 3. Create Private Endpoints:
#    - Automatic DNS record creation
#    - Points to private endpoint IP
#    - Updates when endpoint changes
#
# 4. Resources query names:
#    - VMs, containers resolve via private DNS
#    - Traffic routed to private IPs
#    - Stays on Azure network
#
# Common DNS Zones in This Infrastructure:
#
# 1. Blob Storage (Hub - Centralized):
#    Zone: privatelink.blob.core.windows.net
#    Created in: hub resource group
#    Purpose: All storage private endpoints across environments
#    Linked to: Hub VNet, Dev spoke, UAT spoke, Prod spoke
#    Records: Auto-created by storage private endpoints
#
# 2. Grafana (Hub - Monitoring):
#    Zone: privatelink.grafana.azure.com
#    Created in: hub resource group
#    Purpose: Azure Managed Grafana private access
#    Linked to: Hub VNet
#    Records: Auto-created by Grafana private endpoint
#
# 3. PostgreSQL (Spoke - Per Environment):
#    Zone: <db-name>.postgres.database.azure.com
#    Created in: spoke resource group
#    Purpose: PostgreSQL Flexible Server in specific environment
#    Linked to: Spoke VNet, hub VNet (bastion access)
#    Records: Auto-created by PostgreSQL
#
# 4. AKS (Managed by AKS):
#    Zone: <guid>.privatelink.<region>.azmk8s.io
#    Created in: AKS node resource group (automatic)
#    Purpose: Private AKS API server
#    Linked to: Automatically by AKS, manually to hub/common VNets
#    Records: Auto-managed by AKS
#
# Zone Management Best Practices:
#
# 1. Centralize common zones:
#    - Storage, Key Vault, shared services in hub
#    - Reduces duplication
#    - Single source of truth
#
# 2. Isolate environment-specific zones:
#    - Databases, app-specific services in spoke
#    - Environment isolation
#    - Prevents cross-environment access
#
# 3. Document zone links:
#    - Which VNets have access to which zones
#    - Important for troubleshooting connectivity
#    - Security audit compliance
#
# 4. Monitor DNS queries:
#    - Enable diagnostic logs
#    - Track resolution failures
#    - Identify unauthorized access attempts
#
# DNS Query Example:
#
# From VM in Dev Spoke VNet:
# $ nslookup jcdevstatcstorage.blob.core.windows.net
# Server: 168.63.129.16
# Address: 168.63.129.16#53
#
# Non-authoritative answer:
# jcdevstatcstorage.blob.core.windows.net
#   canonical name = jcdevstatcstorage.privatelink.blob.core.windows.net
# Name: jcdevstatcstorage.privatelink.blob.core.windows.net
# Address: 10.56.48.5
#
# This shows:
# 1. Query goes to Azure DNS (168.63.129.16)
# 2. CNAME to privatelink zone
# 3. Resolves to private IP (10.56.48.5)
# 4. Traffic stays on Azure network
#
# Troubleshooting DNS:
#
# If resolution fails:
# 1. Verify zone exists: az network private-dns zone show
# 2. Check VNet link: az network private-dns link vnet show
# 3. Verify DNS records: az network private-dns record-set list
# 4. Test from VM: nslookup, dig
# 5. Check NSG rules (not blocking DNS)
# 6. Verify private endpoint created
# ==========================================

resource "azurerm_private_dns_zone" "dnszone" {
  # ==========================================
  # DNS Zone Configuration
  # ==========================================
  # Zone name determines the DNS namespace
  # Must match Azure service requirements for private endpoints
  name                = var.name

  # ==========================================
  # Resource Group Assignment
  # ==========================================
  # Typically hub RG for centralized management
  # Zone can be linked to VNets in any subscription
  resource_group_name = var.resourcegroup
  tags = var.tags
}