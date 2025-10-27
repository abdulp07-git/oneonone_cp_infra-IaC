# ============================================
# Private DNS Zone VNet Link Variables
# ============================================
# Defines variables for linking a private DNS zone
# to a virtual network for name resolution

variable "name" {
  description = "Name of the DNS zone virtual network link"
  type        = string
  default     = ""
}

variable "location" {
  description = "Azure region (informational only, DNS zone links are global resources)"
  type        = string
  default     = ""
}

variable "resourcegroup" {
  description = "Resource group containing the private DNS zone"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags to apply to the DNS zone link for organization"
  type        = map(string)
  default     = {}
}

variable "dnszonename" {
  description = "Name of the private DNS zone to link (e.g., 'privatelink.blob.core.windows.net')"
  type        = string
  default     = ""
}

variable "vnetid" {
  description = "Resource ID of the virtual network to link with the DNS zone"
  type        = string
  default     = ""
}