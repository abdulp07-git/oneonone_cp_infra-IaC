# ==========================================
# Azure API Management API Operation Policy Configuration Variables
# ==========================================
# This module applies policies to individual API operations in APIM.
# Policies define the business logic, transformations, and routing rules
# that execute when an operation is invoked.
#
# Architecture Role:
# Client Request → App Gateway → APIM API → APIM Operation → 
# Policy Execution (this module) → Backend Service → Response Processing
#
# Policy Execution Flow:
# Inbound Section:
#   1. Validate request (authentication, rate limiting)
#   2. Transform request (headers, body, parameters)
#   3. Set backend service URL
#   4. Apply security policies
#
# Backend Section:
#   5. Forward request to backend
#   6. Handle timeouts and retries
#
# Outbound Section:
#   7. Transform response (headers, body, status)
#   8. Add CORS headers
#   9. Filter sensitive data
#
# On-Error Section:
#   10. Handle errors and exceptions
#   11. Return formatted error responses
#
# Policy Capabilities:
# - Authentication and authorization (JWT validation, OAuth)
# - Rate limiting and quotas
# - Request/response transformation
# - Header manipulation
# - Caching
# - Backend routing and load balancing
# - Mock responses
# - IP filtering
# - Protocol translation
# - Logging and monitoring
#
# Policy Format:
# Policies are XML files following APIM policy schema:
# <policies>
#   <inbound><!-- Request processing --></inbound>
#   <backend><!-- Backend handling --></backend>
#   <outbound><!-- Response processing --></outbound>
#   <on-error><!-- Error handling --></on-error>
# </policies>
#
# This Infrastructure Usage:
# - Policies stored in ../api-policies/ directory
# - Most operations use "backend.xml" policy
# - Policy defines backend URL (NGINX Ingress service)
# - Sets headers for proper routing
# - Handles request forwarding to AKS
# ==========================================

variable "apim-name" {
  description = <<-EOT
    Name of the Azure API Management service instance.
    
    This is the APIM service where policies will be applied.
    Must match the APIM instance containing the API and operations.
    
    Taken from APIM module output: module.hub_apim.apim-name
    
    Example: "jc-default-hub-apimanager"
    
    The policy becomes part of the request processing pipeline:
    Request → APIM Gateway → API → Operation → Policy (applied here) → Backend
    
    All operations under this APIM share:
    - Gateway-level policies (applied before operation policies)
    - Backend connections
    - Policy expressions and functions
    - Named values and secrets (for policy variables)
  EOT
  type = string
  default = ""
}

variable "api-name" {
  description = <<-EOT
    Name of the API containing the operations.
    
    Policies are applied to operations within this API.
    Must match the API where operations were created.
    
    Taken from API module output: module.hub-api.api-name
    
    Example: "root-api"
    
    Policy scope hierarchy:
    1. Gateway-level policies (all APIs)
    2. API-level policies (all operations in this API)
    3. Operation-level policies (this module - most specific)
    
    Operation policies override API-level policies using <base /> tag:
    - <base />: Include parent (API-level) policies
    - No <base />: Skip parent policies, use only operation policy
    
    In this infrastructure:
    - No API-level policies defined
    - All logic in operation-level policies
    - Each operation can have unique backend routing
  EOT
  type = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where the APIM service is deployed.
    
    Must match the resource group of:
    - APIM service instance
    - Parent API
    - Operations
    
    Typically the hub resource group for centralized management.
    
    Example: "jc-default-hub-rg"
    
    All APIM resources must be in the same resource group.
  EOT
  type = string
  default = ""
}

variable "api_operations" {
  description = <<-EOT
    List of operations with their associated policy files.
    
    This must match the api_operations list used in module-az-api-operation.
    The policy module uses the same list to apply policies to each operation.
    
    Each operation object contains:
    - name: Operation identifier (must match operation created earlier)
    - method: HTTP method (used for documentation, not policy application)
    - url: URL pattern (used for documentation, not policy application)
    - policy: Policy XML filename in ../api-policies/ directory
    
    Operation object structure:
    {
      name   = "get-users"           # Must match operation name
      method = "GET"                  # For reference
      url    = "/api/users/*"         # For reference
      policy = "backend.xml"          # Policy file to apply
    }
    
    Policy File Location:
    - Policies stored in: ../api-policies/<filename>
    - Path relative to Terraform working directory
    - Must exist before applying this module
    
    Policy File Format:
    XML file following APIM policy schema:
```xml
    <policies>
      <inbound>
        <base />
        <set-backend-service base-url="http://backend-service" />
      </inbound>
      <backend>
        <base />
      </backend>
      <outbound>
        <base />
      </outbound>
      <on-error>
        <base />
      </on-error>
    </policies>
Common Policy Files in This Infrastructure:
- backend.xml: Standard backend routing to NGINX Ingress
- websocket.xml: WebSocket-specific handling (if needed)
- health-check.xml: Health endpoint logic (if different)

Policy Application Pattern:
The for_each loop applies policies to operations:
1. Loop through api_operations list
2. For each operation, read the policy file
3. Apply policy content to the operation
4. Operation now has policy attached

Example operations list:
[
  {
    name   = "api-get"
    method = "GET"
    url    = "/api/*"
    policy = "backend.xml"
  },
  {
    name   = "api-post"
    method = "POST"
    url    = "/api/*"
    policy = "backend.xml"
  },
  {
    name   = "healthCheck-get"
    method = "GET"
    url    = "/api/trial-and-demo/v1/health"
    policy = "backend.xml"
  }
]

Policy Reuse:
- Multiple operations can use the same policy file
- Same backend.xml applied to all operations in this setup
- Allows consistent routing and transformation logic
- Changes to backend.xml affect all operations using it

Policy Variables:
Policies can use APIM policy expressions:
- @(context.Request.Url.Path): Current request path
- @(context.Request.Headers.GetValueOrDefault("Host")): Host header
- @(context.Request.Method): HTTP method
- @(context.Api.Name): API name
- @(context.Operation.Name): Operation name

This allows dynamic behavior based on request context.

Best Practices:
- Keep policies DRY (Don't Repeat Yourself) - reuse files
- Use named values for environment-specific configs
- Test policies in APIM test console before deploying
- Version control policy XML files
- Document policy logic and transformations
- Use <base /> to inherit parent policies when appropriate
EOT
  type = list(object({
    name = string
    method = string
    url = string
    policy = string
  }))
}