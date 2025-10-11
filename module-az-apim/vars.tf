# ==========================================
# API Management (APIM) Configuration Variables
# ==========================================
# This module creates an Azure API Management instance with:
# - Internal VNet integration for private access
# - Multiple custom domain support with SSL certificates
# - User-assigned managed identity for Key Vault access
# - Integration with Application Gateway for public exposure
#
# APIM Role in Hub Architecture:
# - Acts as the central API gateway for all spoke environments
# - Routes requests to appropriate AKS clusters based on subdomain
# - Performs API validation, transformation, and policy enforcement
# - Provides unified API management across dev, uat, and prod
# ==========================================

variable "location" {
  description = "Azure region for APIM deployment. Must match the hub resource group location"
  type = string
  default = ""
}

variable "resourcegroup" {
  description = "Hub resource group name where APIM will be deployed"
  type = string
  default = ""
}

variable "name" {
  description = "Name of the API Management instance. Will be used in the Azure management portal and for resource identification"
  type = string
  default = ""
}

variable "domain-name" {
  description = "List of custom domain names for APIM gateway endpoints."
  type = list(string)
  default = []
}

variable "identity" {
  description = "User-assigned managed identity resource ID. Used to access Key Vault for certificate retrieval without storing credentials"
  type = string
}

variable "cert_data" {
  description = "List of Key Vault secret IDs containing SSL certificates for custom domains."
  type = list(string)
  default = []
}

variable "cert_password" {
  description = "List of passwords for SSL certificates (if password-protected)"
  type = list(string)
  default = []
}

variable "apim-subnet" {
  description = "Subnet ID where APIM will be deployed (Internal VNet mode)"
  type = string
  default = ""
}

variable "publisher-name" {
  description = "Organization or publisher name displayed in the developer portal and API documentation"
  type = string
  default = ""
}

variable "publisher-email" {
  description = "Contact email for the API publisher. Used for notifications and developer portal communications"
  type = string
  default = ""
}

variable "apim-sku" {
  description = "APIM SKU and capacity in format"
  type = string
  default = ""
}

variable "tags" {
  description = "Map of tags for resource organization and cost tracking. Applied to APIM and all related resources"
  type        = map(string)
  default     = {}
}
