# ==========================================
# Azure API Management API Operation Policies
# ==========================================
# This module applies XML-based policies to API operations in APIM.
# Policies contain the business logic that executes during request processing.
#
# Policy Execution Pipeline:
#
# Request Flow:
# 1. Client sends: GET https://api.domain.com/api/users
# 2. App Gateway → APIM Gateway
# 3. APIM matches to API and Operation
# 4. ┌─────────────────────────────────┐
#    │ INBOUND POLICY (this resource)  │ ← Executes first
#    │ - Validate authentication       │
#    │ - Check rate limits             │
#    │ - Transform request             │
#    │ - Set backend URL               │
#    └─────────────────────────────────┘
# 5. ┌─────────────────────────────────┐
#    │ BACKEND POLICY                  │
#    │ - Forward to backend            │
#    │ - Handle timeouts               │
#    └─────────────────────────────────┘
# 6. Backend Service processes request
# 7. ┌─────────────────────────────────┐
#    │ OUTBOUND POLICY                 │
#    │ - Transform response            │
#    │ - Add headers                   │
#    │ - Filter data                   │
#    └─────────────────────────────────┘
# 8. Response returned to client
#
# Error Handling:
# If error occurs at any stage:
# ┌─────────────────────────────────┐
# │ ON-ERROR POLICY                 │
# │ - Log error                     │
# │ - Format error response         │
# │ - Return to client              │
# └─────────────────────────────────┘
#
# Policy Structure (XML):
# <policies>
#   <inbound>
#     <base />  <!-- Include parent policies -->
#     <!-- Request processing logic -->
#   </inbound>
#   <backend>
#     <base />
#     <!-- Backend handling logic -->
#   </backend>
#   <outbound>
#     <base />
#     <!-- Response processing logic -->
#   </outbound>
#   <on-error>
#     <base />
#     <!-- Error handling logic -->
#   </on-error>
# </policies>
#
# Policy Components Explained:
#
# <base /> Tag:
# - Includes parent-level policies (API-level or gateway-level)
# - Order matters: <base /> at top = parent executes first
# - Omit <base /> to skip parent policies entirely
#
# Common Policy Operations:
# - <set-backend-service>: Route to backend URL
# - <set-header>: Add/modify/remove headers
# - <set-body>: Transform request/response body
# - <validate-jwt>: JWT token validation
# - <rate-limit>: Throttle requests
# - <cache-lookup>/<cache-store>: Response caching
# - <return-response>: Mock responses
# - <send-request>: Call external services
#
# This Infrastructure's Policy Strategy:
# Most operations use the same "backend.xml" policy:
# 1. Set backend to NGINX Ingress internal service
# 2. Forward all request headers
# 3. Pass through request unchanged
# 4. Let backend handle authentication and logic
#
# APIM acts as a routing gateway, not enforcement point.
# Actual business logic, auth, and validation in backend services.
#
# Policy File Management:
# - Files stored in: ../api-policies/
# - Version controlled alongside Terraform
# - Changes require Terraform apply to deploy
# - Can be updated independently of operations
# ==========================================

resource "azurerm_api_management_api_operation_policy" "policies" {
  for_each              = {for op in var.api_operations : op.name => op}
  api_name              = var.api-name
  api_management_name   = var.apim-name
  resource_group_name   = var.resourcegroup
  operation_id          = each.value.name
  # ==========================================
  # Policy Content
  # ==========================================
  # Reads XML policy file from disk and applies to operation
  #
  # Path breakdown:
  # - path.cwd: Current Terraform working directory (root-hub/)
  # - ../api-policies/: Parent directory, then api-policies folder
  # - each.value.policy: Filename from operation object (backend.xml)
  #
  # Full path example:
  # /path/to/root-hub/../api-policies/backend.xml
  # → /path/to/api-policies/backend.xml
  #
  # file() function:
  # - Reads file content at plan time
  # - Content embedded in Terraform state
  # - Changes to file trigger policy update
  # - File must exist or Terraform fails
  #
  # Policy XML content:
  # The entire XML policy document is read and applied as-is.
  # APIM validates XML syntax and policy semantics.
  # Invalid policies cause deployment to fail.
  #
  # Example backend.xml content:
  # <policies>
  #   <inbound>
  #     <base />
  #     <set-backend-service 
  #       base-url="http://ingress-nginx-controller.ingress-nginx.svc.cluster.local" />
  #     <set-header name="X-Forwarded-For" exists-action="append">
  #       <value>@(context.Request.IpAddress)</value>
  #     </set-header>
  #   </inbound>
  #   <backend>
  #     <base />
  #     <forward-request timeout="120" />
  #   </backend>
  #   <outbound>
  #     <base />
  #   </outbound>
  #   <on-error>
  #     <base />
  #   </on-error>
  # </policies>
  #
  # Backend URL in Policy:
  # Points to NGINX Ingress service inside AKS cluster:
  # - Service: ingress-nginx-controller
  # - Namespace: ingress-nginx
  # - Internal DNS: .svc.cluster.local
  #
  # This creates the flow:
  # APIM → NGINX Ingress (AKS) → Backend Pods
  xml_content           = file("${path.cwd}/../api-policies/${each.value.policy}")
}