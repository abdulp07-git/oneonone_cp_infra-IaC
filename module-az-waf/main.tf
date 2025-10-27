# ==========================================
# Web Application Firewall (WAF) Policy Module
# ==========================================
# This module creates a comprehensive WAF policy that protects web applications
# from common vulnerabilities and attacks.
#
# Security Architecture:
# Internet Traffic → Application Gateway → WAF Policy Inspection →
# Clean Traffic → APIM → Backend Services
#
# Protection Layers (evaluated in order):
# 1. Custom Rules (Priority 10-75): Application-specific security
#    - Path traversal protection
#    - Malicious file upload blocking
#    - Suspicious parameter filtering
#    - CSRF attempt blocking
#    - Next.js specific allowances
#    - Domain-based routing
#
# 2. OWASP Core Rule Set 3.2: Common vulnerability protection
#    - SQL injection
#    - Cross-site scripting (XSS)
#    - Remote file inclusion
#    - Command injection
#    - Session fixation
#    - And 30+ other attack types
#
# 3. Bot Manager Rule Set 1.1: Bot protection
#    - Good bot identification (search engines)
#    - Bad bot blocking (scrapers, scanners)
#    - Unknown bot verification
#
# Rule Evaluation:
# - Custom rules evaluated first (by priority)
# - Managed rules evaluated if no custom rule matches
# - First matching rule action is applied (Block/Allow/Log)
# - Subsequent rules skipped after match
#
# Currently Active Custom Rules:
# - Path traversal blocking (priority 10)
# - Malicious file upload blocking (priority 15)
# - Suspicious parameter blocking (priority 20)
# - CSRF blocking (priority 25)
# - Next.js image optimization allowance (priority 30-35)
# - UAT domain allowance (priority 40)
#
# Disabled Custom Rules (can be enabled if needed):
# - Geo-blocking (priority 50)
# - IP whitelisting (priority 55)
# - Rate limiting (priority 60)
# - API key validation (priority 65)
# - Admin path restriction (priority 75)
# ==========================================

resource "azurerm_web_application_firewall_policy" "waf_policy" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  tags                = var.tags

# ==========================================
  # Policy Settings
  # ==========================================
  # Global WAF behavior configuration
  policy_settings {
    enabled                     = var.policy_enabled
    mode                        = var.firewall_mode
    request_body_check          = var.request_body_check
    file_upload_limit_in_mb     = var.file_upload_limit_mb
    max_request_body_size_in_kb = var.max_request_body_size_kb
  }

# ==========================================
  # Custom Security Rules
  # ==========================================
  # Application-specific rules evaluated before managed rules
  # Lower priority number = evaluated first

  # ==========================================
  # Rule 1: Block Path Traversal Attacks (Priority 10)
  # ==========================================
  # Protects against directory traversal attempts to access:
  # - System files (/etc/passwd, /windows/system32)
  # - Application source code
  # - Configuration files
  #
  # Blocked patterns: ../, ..\\, ....//, etc.

  custom_rules {
  name      = "BlockPathTraversalAttacks"
  priority  = 10
  rule_type = "MatchRule"
  action    = "Block"

  match_conditions {
    match_variables {
      variable_name = "QueryString"
    }
    operator           = "Contains"
    negation_condition = false
    match_values       = ["../", "..\\", "....//", "....\\\\", "/etc/", "/windows/", "/system32/"]
  }
}

# ==========================================
  # Rule 2: Block Malicious File Uploads (Priority 15)
  # ==========================================
  # Prevents upload of dangerous file types:
  # - Executable files (.exe, .bat, .cmd, .sh)
  # - Server-side scripts (.php, .jsp, .asp)
  # - Files with malicious signatures (@evil, @malicious)
  #
  # Protection against remote code execution via file upload
custom_rules {
  name      = "BlockMaliciousFileUploads"
  priority  = 15
  rule_type = "MatchRule"
  action    = "Block"

  match_conditions {
    match_variables {
      variable_name = "QueryString"
    }
    operator           = "Contains"
    negation_condition = false
    match_values       = ["@evil", "@malicious", ".php", ".exe", ".bat", ".cmd", ".sh", ".jsp", ".asp"]
  }
}

# ==========================================
  # Rule 3: Block Suspicious Parameters (Priority 20)
  # ==========================================
  # Filters query strings with suspicious patterns:
  # - evil_, malicious prefixes (automated attack tools)
  # - bottest (bot scanning)
  # - admin&password (credential guessing)
  # - isAdmin=true (privilege escalation attempts)
  # - cache_buster=evil (cache poisoning)
  #
  # Protects against parameter tampering and injection
custom_rules {
  name      = "BlockSuspiciousParameters"
  priority  = 20
  rule_type = "MatchRule"
  action    = "Block"

  match_conditions {
    match_variables {
      variable_name = "QueryString"
    }
    operator           = "Contains"
    negation_condition = false
    match_values       = ["evil_", "malicious", "bottest", "admin&password", "isAdmin=true", "cache_buster=evil"]
  }
}

# ==========================================
  # Rule 4: Block CSRF Attempts (Priority 25)
  # ==========================================
  # Blocks requests with csrf= in query string
  # Prevents Cross-Site Request Forgery attacks
  #
  # Note: CSRF tokens should be in headers/body, not query strings
  # Presence in URL indicates potential attack or misconfiguration
custom_rules {
  name      = "BlockCSRFAttempts"
  priority  = 25
  rule_type = "MatchRule"
  action    = "Block"

  match_conditions {
    match_variables {
      variable_name = "QueryString"
    }
    operator           = "Contains"
    negation_condition = false
    match_values       = ["csrf="]
  }
}


 # ==========================================
  # Rule 5: Allow Next.js Image Optimization (Priority 30)
  # ==========================================
  # Allows Next.js built-in image optimization endpoint
  # Path: /_next/image
  #
  # Next.js uses this for:
  # - Automatic image resizing
  # - Format conversion (WebP)
  # - Lazy loading
  # - CDN optimization
  #
  # Without this rule, OWASP rules may block legitimate image requests
custom_rules {
  name      = "AllowNextJSImageOptimization"
  priority  = 30
  rule_type = "MatchRule"
  action    = "Allow"

  match_conditions {
    match_variables {
      variable_name = "RequestUri"
    }
    operator           = "BeginsWith"
    negation_condition = false
    match_values       = ["/_next/image"]
  }
}

# ==========================================
  # Rule 6: Allow Next.js Assets (Priority 35)
  # ==========================================
  # Allows Next.js static assets and optimized images
  #
  # Paths allowed:
  # - /_next/image: Image optimization
  # - /_next%2Fimage: URL-encoded image path
  # - /_next/static: Static assets (CSS, JS, fonts)
  #
  # Prevents false positives on legitimate framework requests
custom_rules {
  name      = "AllowNextJSAssets"  # Changed name to avoid duplicate
  priority  = 35
  rule_type = "MatchRule"
  action    = "Allow"

  match_conditions {
    match_variables {
      variable_name = "RequestUri"
    }
    operator           = "Contains"
    negation_condition = false
    match_values       = ["/_next/image", 
                          "/_next%2Fimage",
                          "/_next/static"
                          ]
  }
}

# ==========================================
  # Rule 7: Allow UAT Domain (Priority 40)
  # ==========================================
  # Whitelists UAT environment domain
  # Host: uat.enftbazudev.jaspercolin.com
  #
  # Use case:
  # - Testing aggressive rules in UAT without affecting dev
  # - Bypass certain rules for UAT-specific testing
  # - Environment-specific rule tuning

custom_rules {
  name      = "AllowUATDomain"
  priority  = 40
  rule_type = "MatchRule"
  action    = "Allow"

  match_conditions {
    match_variables {
      variable_name = "RequestHeaders"
      selector      = "Host"
    }
    operator           = "Contains"
    negation_condition = false
    match_values       = ["uat.enftbazudev.jaspercolin.com"]
  }
}


#Custom rules disabled as per JC

# ==========================================
  # DISABLED CUSTOM RULES
  # ==========================================
  # The following rules are disabled (enabled = false) but configured
  # for easy activation if needed. Enable by changing enabled = false to true

  # ==========================================
  # Rule 8: Geo-Blocking (Priority 50) - DISABLED
  # ==========================================
  # Blocks traffic from specified countries
  # Currently disabled per JC requirements
  #
  # Enable if needed for:
  # - Reducing attack surface from high-risk regions
  # - Compliance with data sovereignty requirements
  # - Reducing bot traffic

custom_rules {
  name      = "GeoBlockUnwantedCountries"
  priority  = 50
  rule_type = "MatchRule"
  action    = "Block"
  enabled   = false  # Disabled as requested

  match_conditions {
    match_variables {
      variable_name = "RemoteAddr"
    }
    operator           = "GeoMatch"
    negation_condition = false
    match_values       = var.blocked_countries
  }
}

# ==========================================
  # Rule 9: Corporate IP Whitelist (Priority 55) - DISABLED
  # ==========================================
  # Allows traffic from corporate IP ranges
  # Currently disabled per JC requirements
  #
  # Enable for:
  # - Bypassing strict rules for trusted networks
  # - Prioritizing corporate traffic
  # - Reducing false positives for internal tools

custom_rules {
  name      = "AllowCorporateIPs"
  priority  = 55
  rule_type = "MatchRule"
  action    = "Allow"
  enabled   = false  # Disabled as requested

  match_conditions {
    match_variables {
      variable_name = "RemoteAddr"
    }
    operator           = "IPMatch"
    negation_condition = false
    match_values       = var.corporate_ip_ranges
  }
}


 # ==========================================
  # Rule 10: Rate Limiting (Priority 60) - DISABLED
  # ==========================================
  # Limits requests per minute per client IP
  # Currently disabled per JC requirements
  #
  # Enable for:
  # - DoS/DDoS protection
  # - API rate limiting
  # - Preventing resource exhaustion
  #
  # Configuration:
  # - Duration: OneMin (per minute) or FiveMins (per 5 minutes)
  # - Threshold: Max requests in duration
  # - Group by: ClientAddr (per IP)
custom_rules {
  name      = "RateLimitProtection"
  priority  = 60
  rule_type = "RateLimitRule"
  action    = "Block"
  enabled   = false  # Disabled as requested

  rate_limit_duration      = "OneMin"  # Possible values: FiveMins, OneMin
  rate_limit_threshold     = var.rate_limit_threshold       # More than 100 requests per minute
  group_rate_limit_by      = "ClientAddr"  # Group by client IP address

  match_conditions {
    match_variables {
      variable_name = "RemoteAddr"
    }
    operator           = "IPMatch"
    negation_condition = true  # Apply to all IPs (negation of empty match)
    match_values       = ["127.0.0.1"]  # Dummy value since we're negating
  }
}

  # ==========================================
  # Rule 11: API Key Validation (Priority 65) - DISABLED
  # ==========================================
  # Requires valid API key in X-API-Key header
  # Currently disabled per JC requirements
  #
  # Enable for:
  # - API endpoint protection
  # - Preventing unauthorized access
  # - Enforcing API key usage

custom_rules {
  name      = "RequireValidAPIKey"
  priority  = 65
  rule_type = "MatchRule"
  action    = "Block"
  enabled   = false  # Disabled as requested

  match_conditions {
    match_variables {
      variable_name = "RequestHeaders"
      selector      = "X-API-Key"
    }
    operator           = "Contains"
    negation_condition = true  # Block if header does NOT contain valid key
    match_values       = ["valid-api-key-prefix-"]  # Your valid API key pattern
  }
}

  # ==========================================
  # Rule 12: Admin Path Restriction (Priority 75) - DISABLED
  # ==========================================
  # Restricts /admin paths to specific IPs
  # Currently disabled per JC requirements
  #
  # Enable for:
  # - Protecting administrative interfaces
  # - Limiting admin access to office/VPN IPs
  # - Preventing brute force on admin login
custom_rules {
  name      = "RestrictAdminPath"
  priority  = 75
  rule_type = "MatchRule"
  action    = "Block"
  enabled   = false  # Disabled as requested

  match_conditions {
    match_variables {
      variable_name = "RequestUri"
    }
    operator           = "BeginsWith"
    negation_condition = false
    match_values       = ["/admin"]
  }

  match_conditions {
    match_variables {
      variable_name = "RemoteAddr"
    }
    operator           = "IPMatch"
    negation_condition = true  # Block if IP is NOT in the allowed list
    match_values       = [
      "203.0.113.10",    # Example admin IP
      "203.0.113.20",    # Example admin IP
      "10.0.1.0/24"      # Example admin subnet
    ]
  }
}




 # ==========================================
  # Managed Rule Sets
  # ==========================================
  # Azure-managed rules updated automatically by Microsoft


  managed_rules {
    # ==========================================
    # Rule Exclusions
    # ==========================================
    # Prevents false positives for legitimate application patterns
    
    # Exclusion 1: Custom header exemption (example)
    exclusion {
      match_variable          = "RequestHeaderNames"
      selector                = "x-company-secret-header"
      selector_match_operator = "Equals"
    }

      # Exclusion 2: UUID parameter from SQL injection detection
    # UUIDs contain hyphens that trigger SQL injection rules
    # Projects use UUID as identifiers in URLs
    exclusion {
      match_variable          = "RequestArgValues"
      selector                = "project_id"
      selector_match_operator = "Equals"
      excluded_rule_set {
        type    = "OWASP"
        version = "3.2"
        rule_group {
          rule_group_name = "REQUEST-942-APPLICATION-ATTACK-SQLI"
        }
      }
    }

    # Exclusion 3: UUID parameter from SQL injection detection
    exclusion {
      match_variable          = "RequestArgValues"
      selector                = "study_id"
      selector_match_operator = "Equals"
      excluded_rule_set {
        type    = "OWASP"
        version = "3.2"
        rule_group {
          rule_group_name = "REQUEST-942-APPLICATION-ATTACK-SQLI"
        }
      }
    }

# Exclusion 4: UUID parameter from SQL injection detection
    exclusion {
      match_variable          = "RequestArgValues"
      selector                = "session_id"
      selector_match_operator = "Equals"
      excluded_rule_set {
        type    = "OWASP"
        version = "3.2"
        rule_group {
          rule_group_name = "REQUEST-942-APPLICATION-ATTACK-SQLI"
        }
      }
    }

     # Exclusion 5: Limit parameter from protocol enforcement
    # Pagination limit parameters can trigger strict protocol rules
    exclusion {
      match_variable          = "RequestArgNames"
      selector                = "limit"
      selector_match_operator = "Equals"
      excluded_rule_set {
        type    = "OWASP"
        version = "3.2"
        rule_group {
          rule_group_name = "REQUEST-920-PROTOCOL-ENFORCEMENT"
        }
      }
    }



    # CSRF cookie (scoped)
  exclusion {
    match_variable          = "RequestCookieNames"
    selector                = "next-auth.csrf-token"
    selector_match_operator = "Equals"

    excluded_rule_set {
      type    = "OWASP"
      version = "3.2"

      # Add one or more groups that actually fire in logs
      rule_group { rule_group_name = "REQUEST-942-APPLICATION-ATTACK-SQLI" }
      rule_group { rule_group_name = "REQUEST-941-APPLICATION-ATTACK-XSS" }
      # rule_group { rule_group_name = "REQUEST-920-PROTOCOL-ENFORCEMENT" } # only if seen
    }
  }

  # Session cookie chunks (scoped)
  exclusion {
    match_variable          = "RequestCookieNames"
    selector                = "next-auth.session-token."
    selector_match_operator = "StartsWith"

    excluded_rule_set {
      type    = "OWASP"
      version = "3.2"
      rule_group { rule_group_name = "REQUEST-942-APPLICATION-ATTACK-SQLI" }
      rule_group { rule_group_name = "REQUEST-941-APPLICATION-ATTACK-XSS" }
      # rule_group { rule_group_name = "REQUEST-920-PROTOCOL-ENFORCEMENT" } # only if seen
    }
  }


    # ==========================================
    # OWASP Core Rule Set 3.2
    # ==========================================
    # Protects against OWASP Top 10 and common attacks:
    # - SQL Injection
    # - Cross-Site Scripting (XSS)
    # - Local/Remote File Inclusion
    # - Remote Code Execution
    # - PHP Injection
    # - Session Fixation
    # - Scanner Detection
    # - Metadata/Error Leakages
    # - And 30+ more attack types

    managed_rule_set {
      type    = "OWASP"
      version = "3.2"
    }

    # ==========================================
    # Microsoft Bot Manager Rule Set 1.1
    # ==========================================
    # Identifies and filters bot traffic:
    # - Good bots: Search engines, monitoring (allowed)
    # - Bad bots: Scrapers, scanners (blocked/challenged)
    # - Unknown bots: Evaluated based on behavior
    #
    # Bot categories detected:
    # - Search engine crawlers (Google, Bing)
    # - Social media bots (Facebook, Twitter)
    # - Monitoring bots (Pingdom, UptimeRobot)
    # - Malicious bots (scrapers, vulnerability scanners)

    managed_rule_set {
      type    = "Microsoft_BotManagerRuleSet"
      version = "1.1"
    }
  }
}