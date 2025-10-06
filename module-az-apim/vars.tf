variable "location" {
  description = "APIM location"
  type = string
  default = ""
}

variable "resourcegroup" {
  description = "APIM resource group"
  type = string
  default = ""
}

variable "name" {
  description = "APIM name"
  type = string
  default = ""
}

variable "domain-name" {
  description = "Custom domain names used for APIM"
  type = list(string)
  default = []
}

variable "identity" {
  description = "Identity created for APIM"
  type = string
}

variable "cert_data" {
  description = "Holds certificate for each APIM domain"
  type = list(string)
  default = []
}

variable "cert_password" {
  description = "Passwords for each certificate for the APIM domains"
  type = list(string)
  default = []
}

variable "apim-subnet" {
  description = "APIM deployment subnet"
  type = string
  default = ""
}

variable "publisher-name" {
  description = "APIM publisher"
  type = string
  default = ""
}

variable "publisher-email" {
  description = "APIM publisher email"
  type = string
  default = ""
}

variable "apim-sku" {
  description = "SKU used for APIM"
  type = string
  default = ""
}

variable "tags" {
  description = "tags"
  type        = map(string)
  default     = {}
}
