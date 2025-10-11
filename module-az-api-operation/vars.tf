# ==========================================
# Azure API Management API Operation Configuration Variables
# ==========================================
# This module creates individual API operations (endpoints) within an APIM API.
# Operations define the actual HTTP endpoints that clients can call.
#
# Architecture Role:
# Client Request → App Gateway → APIM API → 
# APIM Operation (this module) → Policy Execution → Backend Service
#
# Operations vs API:
# - API (module-az-api): Container/routing table for operations
# - Operation (this module): Individual HTTP endpoint (GET /api/users)
# - Policy (module-az-api-operation-policy): Business logic per operation
#
# Operation Characteristics:
# - Each operation has: HTTP method + URL template
# - Operations are grouped under a parent API
# - Each can have its own policy for request/response handling
# - Support for path parameters, query strings, headers
# - Can define request/response schemas (OpenAPI spec)
#
# Example Operations:
# - GET /api/users → List users
# - POST /api/users → Create user
# - GET /api/users/{id} → Get specific user
# - PUT /api/users/{id} → Update user
# - DELETE /api/users/{id} → Delete user
#
# This Infrastructure Usage:
# - Creates catch-all operations for broad routing
# - Uses wildcards (*) for flexible path matching
# - Policies define backend forwarding logic
# - Supports multiple HTTP methods per path pattern
# ==========================================


variable "apim-name" {
  description = <<-EOT
    Name of the Azure API Management service instance.
    
    This is the parent APIM service containing the API and operations.
    Must match the APIM instance where the API was created.
    
    Taken from APIM module output: module.hub_apim.apim-name
    
    Example: "jc-default-hub-apimanager"
    
    The operation becomes part of the API's endpoint structure:
    https://<apim-name>.azure-api.net/<api-path>/<operation-url>
    
    All operations under this APIM share:
    - Gateway infrastructure
    - Custom domains
    - Gateway-level policies
    - Monitoring and diagnostics
  EOT
  type = string
  default = ""
}

variable "api-name" {
  description = <<-EOT
    Name of the parent API that will contain these operations.
    
    Operations are always created under a specific API definition.
    This establishes the parent-child relationship.
    
    Taken from API module output: module.hub-api.api-name
    
    Example: "root-api"
    
    All operations under the same API share:
    - Base path (if API has a path prefix)
    - API-level policies (applied before operation policies)
    - API visibility and subscription settings
    - API versioning and revision
    
    Operations are scoped to their parent API, meaning:
    - Two different APIs can have operations with same URL
    - Operation names must be unique within an API
    - Operations inherit API's protocol settings (HTTP/HTTPS)
  EOT
  type = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where the APIM service is deployed.
    
    Must match the resource group of the APIM service and API.
    Typically the hub resource group for centralized management.
    
    Example: "jc-default-hub-rg"
    
    All APIM resources (service, APIs, operations, policies)
    must be in the same resource group as the APIM instance.
  EOT
  type = string
  default = ""
}

variable "api_operations" {
  description = <<-EOT
    List of API operations to create under the API.
    
    Each operation defines:
    - name: Unique identifier within the API
    - method: HTTP method (GET, POST, PUT, DELETE, PATCH, OPTIONS, etc.)
    - url: URL template/pattern for the operation
    - policy: Policy file name to apply to this operation
    
    Operation object structure:
    {
      name   = "operation-id"        # Unique ID (no spaces, lowercase)
      method = "GET"                  # HTTP method
      url    = "/api/users/*"         # URL pattern (* for wildcard)
      policy = "backend.xml"          # Policy file in api-policies/ folder
    }
    
    URL Template Patterns:
    - Exact match: "/api/users"
    - Wildcard: "/api/users/*" (matches /api/users/anything)
    - Path parameter: "/api/users/{id}" (captures id as parameter)
    - Multiple wildcards: "/api/*/users/*"
    
    HTTP Methods:
    - GET: Retrieve resources
    - POST: Create new resources
    - PUT: Update/replace resources
    - PATCH: Partial update
    - DELETE: Remove resources
    - OPTIONS: CORS preflight
    - HEAD: Metadata only
    
    Policy Assignment:
    - Each operation can have a unique policy
    - Policy file must exist in ../api-policies/ directory
    - Policy defines backend routing, transformations, auth
    - Applied after API-level policies (if any)
    
    Example operations list:
    [
      {
        name   = "get-users"
        method = "GET"
        url    = "/api/users"
        policy = "backend.xml"
      },
      {
        name   = "create-user"
        method = "POST"
        url    = "/api/users"
        policy = "backend-with-validation.xml"
      },
      {
        name   = "websocket-endpoint"
        method = "GET"
        url    = "/api/*/ws/*"
        policy = "websocket.xml"
      }
    ]
    
    Operation Naming Best Practices:
    - Use kebab-case: "get-user", "create-order"
    - Include method: "get-users", "post-users"
    - Be descriptive: "get-user-by-id" not "op1"
    - Keep unique within API: Each operation needs distinct name
    
    URL Pattern Best Practices:
    - Use wildcards sparingly (can cause routing conflicts)
    - More specific patterns should be defined first
    - Avoid overlapping patterns that could match same request
    - Test routing with various URLs to ensure correct matching
    
    Common Pattern in This Infrastructure:
    - Catch-all operations with wildcards
    - Same policy (backend.xml) for most operations
    - Separate operations per HTTP method
    - Specific routes for special endpoints (health checks, WebSocket)
  EOT
  type = list(object({
    name = string
    method = string
    url = string
    policy = string
  }))
}