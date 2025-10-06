variable "name" {
  description = "Name of the AKS cluster"
  type    = string
  default = ""
}

variable "location" {
  description = "Location of the AKS cluster"
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = "Resource group of the AKS cluster"
  type    = string
  default = ""
}

variable "tags" {
  description = "Tags for AKS"
  type        = map(string)
  default     = {}
}

variable "vmsize" {
  description = "VM size used for AKS default node pool"
  type        = string
  default     = ""
}

variable "subnetid" {
  description = "Subnet of AKS"
  type        = string
  default     = ""
}

variable "min_node_count" {
  description = "Minimum Node count"
  type        = string
  default     = ""
}

variable "max_node_count" {
  description = "Maximum Node count"
  type        = string
  default     = ""
}

variable "aksversion" {
  description = "AKS version"
  type        = string
  default     = ""
}

variable "sku" {
  description = "AKS SKU"
  type        = string
  default     = ""
}

variable "aks_svc_cidr" {
  description = "CIDR for the AKS services"
  type        = list(string)
  default     = []
}

variable "aks_svc_dns_ip" {
  description = "Service DNS IP"
  type    = string
  default = ""
}

variable "log_analytics_workspace_id" {
  description = "Taken from monitor module. OTEL send logs to log analytics"
  type = string
}

variable "data_collection_rule_id" {
  description = "Taken from monitor module. For Prometheus"
  type = string
}

variable "cpu_vmsize" {
  description = "VM size used for CPU intensive node pool"
  type        = string
  default     = "Standard_F4s_v2"
}

variable "cpu_nodcount" {
  description = "Initial node count for CPU node pool"
  type        = number
  default     = 0
}

variable "cpu_minnode" {
  description = "Minimum node count for CPU node pool"
  type = number
  default = 0
}
variable "cpu_maxnode" {
  description = "Maximum node count for CPU node pool"
  type = number
  default = 10
}