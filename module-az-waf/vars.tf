# modules/waf-policy/variables.tf

variable "name" {
  description = "Name prefix for the WAF policy"
  type        = string
}

variable "resourcegroup" {
  description = "Name of the resource group"
  type        = string
}

variable "location" {
  description = "Azure region location"
  type        = string
}

variable "tags" {
  description = "Tags to apply to the WAF policy"
  type        = map(string)
  default     = {}
}

variable "policy_enabled" {
  description = "Enable WAF policy"
  type        = bool
  default     = true
}

variable "firewall_mode" {
  description = "WAF firewall mode - Detection or Prevention"
  type        = string
  default     = "Prevention"
}

variable "request_body_check" {
  description = "Enable request body check"
  type        = bool
  default     = false  # Disabled initially to prevent blocking
}

variable "file_upload_limit_mb" {
  description = "File upload limit in MB"
  type        = number
  default     = 500  # Higher limit initially
}

variable "max_request_body_size_kb" {
  description = "Maximum request body size in KB"
  type        = number
  default     = 128
}

variable "rule_set_type" {
  description = "Rule set type"
  type        = string
  default     = "OWASP"
}

variable "rule_set_version" {
  description = "Rule set version"
  type        = string
  default     = "3.2"
}


variable "blocked_countries" {
  description = "List of country codes to block"
  type        = list(string)
  default     = ["CN", "RU", "KP", "IR"]
}

variable "corporate_ip_ranges" {
  description = "List of corporate IP ranges to whitelist"
  type        = list(string)
  default     = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"]
}

variable "rate_limit_threshold" {
  description = "Rate limit threshold per minute"
  type        = number
  default     = 100
}

variable "admin_allowed_ips" {
  description = "IP addresses allowed to access admin paths"
  type        = list(string)
  default     = ["203.0.113.10", "203.0.113.20"]
}