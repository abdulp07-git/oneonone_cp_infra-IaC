variable "name" {
  type        = string
  description = "The name of the WebSocket API"
}

variable "resourcegroup" {
  type        = string
  description = "The name of the resource group"
}

variable "apim-name" {
  type        = string
  description = "The name of the API Management service"
}

variable "revision" {
  type        = string
  description = "The revision number of the API"
  default     = "1"
}

variable "display-name" {
  type        = string
  description = "The display name of the API"
}

variable "path" {
  type        = string
  description = "The URL path suffix for the API (e.g., 'ws')"
}

variable "service_url" {
  type        = string
  description = "The backend WebSocket service URL (e.g., 'ws://10.56.16.34')"
}

variable "subscription_required" {
  type        = bool
  description = "Whether subscription is required to access the API"
  default     = false
}

# variable "policy_file" {
#   type        = string
#   description = "The name of the policy XML file in the api-policies directory"
# }