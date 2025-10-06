resource "azurerm_web_application_firewall_policy" "waf_policy" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  tags                = var.tags

  # Policy settings - Prevention mode but completely empty initially
  policy_settings {
    enabled                     = var.policy_enabled
    mode                        = var.firewall_mode
    request_body_check          = var.request_body_check
    file_upload_limit_in_mb     = var.file_upload_limit_mb
    max_request_body_size_in_kb = var.max_request_body_size_kb
  }

  # Custom rules section - Add before managed_rules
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

# 1. Geo-blocking rule - Block traffic from unwanted countries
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

# 2. IP Whitelist - Allow traffic from corporate IP ranges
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


# 3. Rate Limiting - Block excessive requests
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

# 4. Header Inspection - Block requests missing or with invalid API key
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






  managed_rules {
    # Existing exclusion for headers
    exclusion {
      match_variable          = "RequestHeaderNames"
      selector                = "x-company-secret-header"
      selector_match_operator = "Equals"
    }

    # Exclusion 1: UUID parameter values from SQL injection detection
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

    # Exclusion 2: UUID parameter values from SQL injection detection  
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

    # Exclusion 3: UUID parameter values from SQL injection detection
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

    # Exclusion 4: Limit parameter from protocol enforcement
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

    managed_rule_set {
      type    = "OWASP"
      version = "3.2"
    }
    managed_rule_set {
      type    = "Microsoft_BotManagerRuleSet"
      version = "1.1"
    }
  }
}