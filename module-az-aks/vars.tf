# ==========================================
# AKS Cluster Configuration Variables
# ==========================================
# This module creates an Azure Kubernetes Service (AKS) cluster with:
# - Private cluster configuration for enhanced security
# - Auto-scaling default node pool for general workloads
# - Dedicated CPU-intensive node pool for transcoding tasks
# - Integration with Azure Monitor (Prometheus and Log Analytics)
# - User Defined Routing for outbound traffic through Azure Firewall

variable "name" {
  description = "Name of the AKS cluster. Used as the DNS prefix and resource identifier"
  type        = string
  default     = ""
}

variable "location" {
  description = "Azure region where the AKS cluster will be deployed (e.g., centralindia, eastus)"
  type        = string
  default     = ""
}

variable "resourcegroup" {
  description = "Resource group name where the AKS cluster will be created"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Map of tags to apply to the AKS cluster and its resources. Used for cost tracking and resource organization"
  type        = map(string)
  default     = {}
}

variable "vmsize" {
  description = "VM size for the default node pool. Recommended: Standard_D4as_v5 or higher for production workloads"
  type        = string
  default     = ""
}

variable "subnetid" {
  description = "Subnet ID where AKS nodes will be deployed. Should be a dedicated subnet with sufficient IP space"
  type        = string
  default     = ""
}

variable "min_node_count" {
  description = "Minimum number of nodes in the default node pool. Set to 1 for cost optimization in non-prod, 3+ for production"
  type        = string
  default     = ""
}

variable "max_node_count" {
  description = "Maximum number of nodes the default pool can scale to. Should accommodate peak workload requirements"
  type        = string
  default     = ""
}

variable "aksversion" {
  description = "Kubernetes version for the cluster and node pools. Must be a supported AKS version (e.g., 1.32.4)"
  type        = string
  default     = ""
}

variable "sku" {
  description = "AKS SKU tier. Options: Free (dev/test), Standard (production with SLA)"
  type        = string
  default     = ""
}

variable "aks_svc_cidr" {
  description = "CIDR range for Kubernetes services (ClusterIP). Must not overlap with VNet or pod CIDR. Example: ['172.16.0.0/20']"
  type        = list(string)
  default     = []
}

variable "aks_svc_dns_ip" {
  description = "IP address for Kubernetes DNS service (kube-dns/CoreDNS). Must be within aks_svc_cidr range. Example: 172.16.0.10"
  type        = string
  default     = ""
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for AKS container insights. Enables OTEL logging and monitoring integration"
  type        = string
}

variable "data_collection_rule_id" {
  description = "Data Collection Rule ID for Prometheus metrics collection from AKS cluster"
  type        = string
}

# ==========================================
# CPU-Intensive Node Pool Configuration
# ==========================================
# These variables configure a specialized node pool for high-CPU workloads
# such as video transcoding. The pool uses node taints and labels for
# workload isolation and starts at zero nodes to minimize costs.

variable "cpu_vmsize" {
  description = "VM size for CPU-intensive node pool. Standard_F-series VMs are optimized for compute workloads"
  type        = string
  default     = "Standard_F4s_v2"
}

variable "cpu_nodcount" {
  description = "Initial node count for CPU node pool. Set to 0 to avoid costs when no transcoding jobs are running"
  type        = number
  default     = 0
}

variable "cpu_minnode" {
  description = "Minimum nodes for CPU pool autoscaling. Set to 0 to allow complete scale-down when idle"
  type        = number
  default     = 0
}

variable "cpu_maxnode" {
  description = "Maximum nodes for CPU pool autoscaling. Adjust based on expected concurrent transcoding workload"
  type        = number
  default     = 10
}