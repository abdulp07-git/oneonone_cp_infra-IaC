# ==========================================
# Firewall Rule Collection Configuration Variables
# ==========================================
# This module creates network and application rule collections for Azure Firewall.
# Currently configured to ALLOW ALL traffic for maximum compatibility.
#
# Rule Types:
# 1. Network Rules: Layer 3/4 filtering (IP addresses, ports, protocols)
# 2. Application Rules: Layer 7 filtering (FQDNs, URLs, HTTP/HTTPS)
#
# Current Configuration:
# - Allow all network traffic (any protocol, any port, any destination)
# - Allow all HTTP/HTTPS traffic (any FQDN)
# - Used during initial deployment and testing
#
# Production Recommendation:
# Replace with restrictive rules based on actual requirements:
# - AKS required endpoints (see Azure documentation)
# - Container registry (ACR) access
# - Azure services (monitoring, key vault, storage)
# - External dependencies (package managers, APIs)
#
# Rule Processing:
# 1. Rules evaluated in priority order (lower number = higher priority)
# 2. First matching rule action applied (Allow/Deny)
# 3. Implicit deny at end (if no rules match)
# 4. Network rules processed before application rules
#
# Environment Isolation:
# - Each spoke (dev, uat) has separate rule collections
# - Different priorities prevent rule conflicts
# - Source subnet filtering isolates environments
# ==========================================

variable "resourcegroup" {
  description = <<-EOT
    Hub resource group name where firewall exists.
    
    Must match the firewall's resource group.
    Rules cannot be created in different resource group than firewall.
  EOT
  type    = string
  default = ""
}

variable "fwname" {
  description = <<-EOT
    Name of the Azure Firewall to attach rules to.
    
    Retrieved from module-az-network-firewall output: name
    
    Example: "jc-default-hub-hub-firewall"
    
    All rule collections are attached to this firewall instance.
  EOT
  type    = string
  default = ""
}
variable "region" {
  description = <<-EOT
    Azure region for metadata (not used in rule configuration).
    
    Rules are global to the firewall, not region-specific.
    Provided for consistency with other modules.
  EOT
  type    = string
  default = ""
}

variable "source_subnet" {
  description = <<-EOT
    List of source subnet CIDR ranges that these rules apply to.
    
    Purpose:
    - Restricts rules to specific spoke environments
    - Prevents cross-environment traffic
    - Enables environment-specific policies
    
    Examples:
    - Dev spoke AKS subnet: ["10.56.16.0/20"]
    - UAT spoke AKS subnet: ["10.57.16.0/20"]
    
    When set to ["*"]:
    - Rules apply to all source addresses
    - Used for shared rules across environments
    
    Current Configuration:
    - Each environment has dedicated rule collection
    - Source subnet identifies the environment
    - Allows different policies per environment
  EOT
  type    = list(string)
  default = []
}

variable "priority" {
  description = <<-EOT
    Priority for the rule collection (1-65000).
    Lower number = higher priority, evaluated first.
    
    Priority Assignment Strategy:
    - 100: Dev environment rules
    - 101: UAT environment rules
    - 102: Prod environment rules
    - 200-299: Shared infrastructure rules
    - 300-399: Emergency override rules
    
    Rule Evaluation:
    1. All rule collections sorted by priority
    2. Rules within collection evaluated sequentially
    3. First matching rule action applied
    4. Remaining rules skipped
    
    Best Practices:
    - Leave gaps between priorities (100, 110, 120)
    - Allows inserting rules without renumbering
    - Group related rules in same collection
    - Document priority scheme
    
    Example:
    - Dev (priority 100): Evaluated before UAT (101)
    - If dev rule matches, UAT rules never evaluated
  EOT
  type = string
}

variable "env" {
  description = <<-EOT
    Environment identifier for rule collection naming.
    
    Used to construct rule collection names:
    - Network rules: "NetRules-<env>"
    - Application rules: "AppRules-<env>"
    
    Examples:
    - env = "dev": Creates "NetRules-dev" and "AppRules-dev"
    - env = "uat": Creates "NetRules-uat" and "AppRules-uat"
    
    Benefits:
    - Clear identification of rules by environment
    - Easy to manage environment-specific policies
    - Audit trail shows which environment a rule belongs to
  EOT
  type = string
}