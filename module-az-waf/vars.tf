
# ==========================================
# Web Application Firewall Policy Configuration Variables
# ==========================================
# This module creates a WAF policy that provides security filtering for:
# - Application Gateway (attached to protect all inbound traffic)
# - OWASP Core Rule Set for common vulnerability protection
# - Custom rules for application-specific security requirements
# - Managed rules for bot protection
#
# Security Layers:
# 1. Custom Rules (priority 10-75): Application-specific security
# 2. OWASP Rule Set 3.2: Protection against OWASP Top 10 vulnerabilities
# 3. Bot Manager Rule Set 1.1: Bot detection and mitigation
#
# WAF Position in Architecture:
# Internet → Application Gateway + WAF → APIM → AKS
#
# The WAF inspects and filters all HTTP/HTTPS traffic before it reaches
# APIM and backend services, providing defense-in-depth security.
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the WAF policy.
    
    Used for:
    - Policy identification in Azure portal
    - Resource naming and organization
    - Linking to Application Gateway
    
    Example: "jc-waf" creates policy "jc-waf"
  EOT
  type        = string
}

variable "resourcegroup" {
  description = "Hub resource group name where WAF policy will be created"
  type        = string
}

variable "location" {
  description = "Azure region for WAF policy deployment. Must match Application Gateway location"
  type        = string
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type        = map(string)
  default     = {}
}

variable "policy_enabled" {
  description = <<-EOT
    Enable or disable the WAF policy.
    
    Options:
    - true: Policy active, rules enforced
    - false: Policy disabled, traffic flows without inspection
    
    Use case for disabling:
    - Troubleshooting connectivity issues
    - Performance testing without WAF overhead
    - Temporary bypass during incident response
    
    Recommended: true for all environments
  EOT
  type        = bool
  default     = true
}

variable "firewall_mode" {
  description = <<-EOT
    WAF operating mode.
    
    Options:
    - Detection: Logs threats but allows traffic (monitoring only)
    - Prevention: Blocks malicious traffic (active protection)
    
    Best Practices:
    1. Start with Detection mode in new deployments
    2. Monitor logs for false positives
    3. Add exclusions for legitimate traffic patterns
    4. Switch to Prevention mode for production
    
    Current deployment: Prevention mode (active protection)
  EOT
  type        = string
  default     = "Prevention"
}

variable "request_body_check" {
  description = <<-EOT
    Enable inspection of HTTP request body content.
    
    When enabled, WAF inspects:
    - POST request bodies
    - JSON/XML payloads
    - Form data
    - File uploads
    
    Trade-offs:
    - Increased security (detects payload-based attacks)
    - Higher latency (body inspection overhead)
    - Potential false positives with complex payloads
    
    Recommended:
    - false initially (reduce false positives during tuning)
    - true for production after exclusions configured
    
    Currently: false (optimized for initial deployment)
  EOT
  type        = bool
  default     = false  # Disabled initially to prevent blocking
}

variable "file_upload_limit_mb" {
  description = <<-EOT
    Maximum file upload size in MB.
    
    Range: 1-750 MB for WAF_v2
    
    Considerations:
    - Application requirements (video uploads, documents)
    - Security vs usability trade-off
    - Larger limits increase attack surface
    - Backend server limits should align
    
    Examples:
    - 100 MB: Document uploads, images
    - 500 MB: Video uploads, large files
    - 750 MB: Maximum allowed, use carefully
    
    Current setting: 500 MB (generous for most use cases)
  EOT
  type        = number
  default     = 500  # Higher limit initially
}

variable "max_request_body_size_kb" {
  description = <<-EOT
    Maximum request body size in KB for inspection.
    
    Range: 1-128 KB for WAF_v2
    
    Purpose:
    - Limits size of request body WAF will inspect
    - Prevents DoS via large request bodies
    - Protects WAF resources from exhaustion
    
    Note: This is for inspection limit, not upload limit
    Larger requests are allowed but not fully inspected
    
    Recommended: 128 KB (maximum, best protection)
  EOT
  type        = number
  default     = 128
}

variable "rule_set_type" {
  description = <<-EOT
    Type of managed rule set to use.
    
    Available options:
    - OWASP: Open Web Application Security Project rules
    - Microsoft_DefaultRuleSet: Legacy Microsoft rules (deprecated)
    
    OWASP provides:
    - Protection against OWASP Top 10 vulnerabilities
    - Regular updates from security community
    - Industry standard rule set
    - Better coverage and detection
    
    Recommended: OWASP (industry standard)
  EOT
  type        = string
  default     = "OWASP"
}

variable "rule_set_version" {
  description = <<-EOT
    Version of the OWASP rule set.
    
    Available versions:
    - 3.2: Latest stable (recommended)
    - 3.1: Previous stable
    - 3.0: Older version
    
    Version 3.2 includes:
    - Enhanced detection capabilities
    - Reduced false positives
    - Better performance
    - Latest vulnerability protection
    
    Recommended: 3.2 (latest stable)
  EOT
  type        = string
  default     = "3.2"
}


variable "blocked_countries" {
  description = <<-EOT
    List of country codes to block via geo-filtering.
    
    Format: ISO 3166-1 alpha-2 country codes
    
    Examples:
    - CN: China
    - RU: Russia
    - KP: North Korea
    - IR: Iran
    
    Use cases:
    - Reduce attack surface from high-risk regions
    - Compliance requirements (data sovereignty)
    - Reduce bot traffic from specific countries
    
    Note: Custom rule for geo-blocking currently disabled
    Enable in WAF policy if needed for your use case
    
    Current: CN, RU, KP, IR (example high-risk countries)
  EOT
  type        = list(string)
  default     = ["CN", "RU", "KP", "IR"]
}

variable "corporate_ip_ranges" {
  description = <<-EOT
    List of corporate IP ranges to whitelist.
    
    Format: CIDR notation (e.g., "10.0.0.0/8")
    
    Common private ranges:
    - 10.0.0.0/8: Class A private
    - 172.16.0.0/12: Class B private
    - 192.168.0.0/16: Class C private
    
    Use cases:
    - Bypass certain WAF rules for trusted IPs
    - Prioritize traffic from corporate networks
    - Reduce false positives for internal tools
    
    Note: Custom rule currently disabled
    Enable if whitelisting needed for internal access
  EOT
  type        = list(string)
  default     = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"]
}

variable "rate_limit_threshold" {
  description = <<-EOT
    Maximum requests per minute per client IP.
    
    Range: 1-unlimited
    
    Purpose:
    - Prevent DoS/DDoS attacks
    - Limit abuse and resource exhaustion
    - Protect backend from overload
    
    Considerations:
    - Legitimate users behind NAT (shared IP)
    - API clients with high request rates
    - Load testing scenarios
    
    Examples:
    - 100: Restrictive (may affect legitimate users)
    - 1000: Moderate (good balance)
    - 10000: Permissive (high-traffic APIs)
    
    Note: Rate limiting rule currently disabled
    Enable if DoS protection needed
    
    Current: 100 requests/minute
  EOT
  type        = number
  default     = 100
}

variable "admin_allowed_ips" {
  description = <<-EOT
    IP addresses allowed to access admin paths.
    
    Format: List of IP addresses
    
    Use case:
    - Restrict /admin paths to specific IPs
    - Protect administrative interfaces
    - Prevent unauthorized access attempts
    
    Example IPs:
    - 203.0.113.10: Office IP
    - 203.0.113.20: VPN exit IP
    - 10.0.1.0/24: Corporate subnet
    
    Note: Admin path restriction rule currently disabled
    Enable if admin interface protection needed
  EOT
  type        = list(string)
  default     = ["203.0.113.10", "203.0.113.20"]
}