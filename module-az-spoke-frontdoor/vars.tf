variable "name" {
  type = string
}

variable "origin_name" {
  description = "Name of the origin"
  type = string
}

variable "patterns_to_match" {
  description = "Patterns to match for routing"
  type = list(string)
}


variable "origin_hostname" {
  type = string
}

variable "location" {
  type = string
}

variable "private_link_target_id" {
  description = "Private link target id"
  type = string
}

variable "frontdoor_profile_id" {
  description = "Frontdoor profile id"
  type = string
}

variable "frontdoor_endpoint_id" {
  description = "Frontdoor endpoint id"
  type = string
}

variable "frontdoor_sku_name" {
  description = "Frontdoor SKU"
  type = string
}

variable "https_redirect_enabled" {
  description = "frontdoor parameters"
  type = string
}

variable "compression_enabled" {
  description = "frontdoor parameters"
  type = string
}

variable "tags" {
  type = map(string)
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

variable "cdn_frontdoor_origin_path" {
  description = "Frontdoor origin path"
  type = string
}




