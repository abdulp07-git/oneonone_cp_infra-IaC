# ==========================================
# Azure API Management API Operations
# ==========================================
# This module creates individual HTTP operations (endpoints) within an APIM API.
# Each operation represents a callable endpoint that clients can invoke.
#
# Architecture Context:
# Operations are the actual routing rules that APIM uses to handle requests:
#
# Request Flow:
# 1. Client: GET https://api.domain.com/api/users/123
# 2. App Gateway: Forwards to APIM private IP
# 3. APIM API: Matches request to this API (based on host/path)
# 4. APIM Operation (this resource): Matches HTTP method + URL pattern
# 5. Operation Policy: Executes (auth, transform, route to backend)
# 6. Backend: Receives proxied request
# 7. Response: Flows back through operation policy → APIM → App Gateway → Client
#
# Operation Matching Logic:
# APIM evaluates operations in order to find a match:
# 1. HTTP method must match (GET, POST, etc.)
# 2. URL pattern must match the request path
# 3. First matching operation is selected
# 4. Operation's policy is executed
#
# URL Pattern Matching:
# - Exact: /api/users → matches only /api/users
# - Wildcard: /api/users/* → matches /api/users/123, /api/users/123/profile
# - Parameter: /api/users/{id} → captures {id} as parameter
#
# Multiple Operations Strategy:
# This module uses for_each to create multiple operations from a list.
# Each operation can have:
# - Different HTTP methods
# - Different URL patterns
# - Different policies
#
# Why Separate Operations Per Method?
# In this infrastructure, we create separate operations for each HTTP method
# (GET, POST, PUT, DELETE) even if they use the same URL pattern:
# - Allows method-specific policies
# - Better monitoring (track GET vs POST separately)
# - Granular access control per method
# - Clear API documentation
#
# Response Configuration:
# Each operation defines expected responses (status codes, descriptions).
# This is used for:
# - API documentation generation
# - Developer portal display
# - Response validation (if enabled)
# - OpenAPI/Swagger spec generation
# ==========================================

resource "azurerm_api_management_api_operation" "operation" {

  # ==========================================
  # for_each Loop Configuration
  # ==========================================
  # Creates multiple operations from the api_operations list
  # Uses operation name as the unique key
  # 
  # Transformation: list → map
  # Input: [{name="op1"...}, {name="op2"...}]
  # Output: {"op1" = {name="op1"...}, "op2" = {name="op2"...}}
  #
  # Access in loop:
  # - each.key = operation name ("get-users")
  # - each.value = full operation object {name, method, url, policy}

  for_each              = {for op in var.api_operations : op.name => op}

  # ==========================================
  # Operation Identification
  # ==========================================
  # operation_id: Unique identifier for this operation within the API
  # Must be unique across all operations in the parent API
  # Used in URLs, policies, and monitoring

  operation_id          = each.value.name

  # ==========================================
  # Parent API Reference
  # ==========================================
  # Links this operation to its parent API
  # Establishes the hierarchy: APIM Service → API → Operation

  api_name              = var.api-name
  api_management_name   = var.apim-name
  resource_group_name   = var.resourcegroup

  # ==========================================
  # Operation Display Configuration
  # ==========================================
  # display_name: Human-readable name shown in Azure Portal
  # Using same value as operation_id for simplicity
  # Could be more descriptive: "Get User By ID"

  display_name          = each.value.name

  # ==========================================
  # HTTP Method Configuration
  # ==========================================
  # The HTTP verb this operation responds to
  # Common methods: GET, POST, PUT, PATCH, DELETE, OPTIONS, HEAD
  # Only requests with matching method will trigger this operation

  method                = each.value.method

  # ==========================================
  # URL Template Configuration
  # ==========================================
  # URL pattern that this operation matches
  # Supports:
  # - Exact paths: /api/users
  # - Wildcards: /api/users/* (matches anything after /users/)
  # - Path parameters: /api/users/{id} (captures {id})
  #
  # Examples from this infrastructure:
  # - "/api/*" → Catches all /api/* requests
  # - "/api/trial-and-demo/v1/health" → Exact health check endpoint
  # - "/*" → Catch-all for any path

  url_template          = each.value.url

  # ==========================================
  # Response Definition
  # ==========================================
  # Defines expected responses for documentation and validation
  # Status 200 is the default success response
  # 
  # Additional responses can be added:
  # response {
  #   status_code = 400
  #   description = "Bad request"
  # }
  # response {
  #   status_code = 401
  #   description = "Unauthorized"
  # }
  #
  # Response definitions:
  # - Appear in API documentation
  # - Used by developer portal
  # - Can be used for response validation
  # - Generate OpenAPI/Swagger specs
    response {
        status_code = 200
        description = "Successful response"
    }
}