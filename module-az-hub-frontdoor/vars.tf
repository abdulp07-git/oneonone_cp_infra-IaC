variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "location" {
  description = "Azure region location"
  type        = string
}

variable "frontdoor_profile_name" {
  description = "Name of the Front Door profile"
  type        = string
}

variable "frontdoor_endpoint_name" {
  description = "Name of the Front Door endpoint"
  type        = string
}

variable "origin_group_name" {
  description = "Name of the origin group"
  type        = string
  default     = "static-assets-origin-group"
}


variable "frontdoor_sku_name" {
  description = "Front Door SKU name"
  type        = string
  default     = "Premium_AzureFrontDoor"
  validation {
    condition = contains([
      "Standard_AzureFrontDoor",
      "Premium_AzureFrontDoor"
    ], var.frontdoor_sku_name)
    error_message = "Front Door SKU must be either Standard_AzureFrontDoor or Premium_AzureFrontDoor."
  }
}

variable "https_redirect_enabled" {
  description = "Enable HTTPS redirect"
  type        = bool
  default     = true
}

variable "compression_enabled" {
  description = "Enable compression"
  type        = bool
  default     = true
}

variable "query_string_caching_behavior" {
  description = "Query string caching behavior"
  type        = string
  default     = "IgnoreQueryString"
  validation {
    condition = contains([
      "IgnoreQueryString",
      "UseQueryString",
      "IgnoreSpecifiedQueryStrings",
      "IncludeSpecifiedQueryStrings"
    ], var.query_string_caching_behavior)
    error_message = "Query string caching behavior must be a valid option."
  }
}

variable "route_patterns" {
  description = "Route patterns to match"
  type        = list(string)
  default     = ["/*"]
}

variable "origin_response_timeout_seconds" {
  description = "Origin response timeout in seconds"
  type        = number
  default     = 60
}

variable "forwarding_protocol" {
  description = "Protocol to use when forwarding requests to origin"
  type        = string
  default     = "HttpsOnly"
  validation {
    condition = contains([
      "HttpOnly",
      "HttpsOnly",
      "MatchRequest"
    ], var.forwarding_protocol)
    error_message = "Forwarding protocol must be HttpOnly, HttpsOnly, or MatchRequest."
  }
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default = {
    Environment = "dev"
    Purpose     = "cdn"
    ManagedBy   = "terraform"
  }
}