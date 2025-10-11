# ==========================================
# Azure API Management API Configuration Variables
# ==========================================
# This module creates API definitions within Azure APIM that serve as:
# - Routing endpoints for backend services (AKS via NGINX Ingress)
# - Policy enforcement points for security, transformation, and throttling
# - Abstraction layer between clients and backend implementations
# - Centralized API governance and versioning
#
# Architecture Role:
# Client Request → App Gateway → APIM (this API definition) → 
# Backend (NGINX Ingress) → AKS Services
#
# APIM API Features:
# - URL path routing and rewriting
# - API versioning and revision management
# - Protocol translation (HTTP/HTTPS)
# - Request/response transformation
# - Rate limiting and quotas
# - Authentication and authorization
# - Request validation and filtering
#
# This module creates the API skeleton; operations and policies
# are added by separate modules (module-az-api-operation and
# module-az-api-operation-policy).
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the API definition in APIM.
    
    This is the internal identifier used by APIM for routing
    and management. It's different from the display name shown
    in the Azure Portal.
    
    Naming convention: Use descriptive, lowercase names
    Example: "root-api", "backend-api", "admin-api"
    
    This name is referenced by:
    - API operations (endpoints under this API)
    - API policies (applied to all operations)
    - Monitoring and diagnostics
    
    Note: Cannot be changed after creation without recreating the API
  EOT
  type = string
  default = ""
}

variable "location" {
  description = <<-EOT
    Azure region for the API definition.
    
    Note: This is typically not used for API definitions as they
    inherit the location from the APIM service instance.
    
    The actual APIM service location determines where:
    - API configurations are stored
    - Request processing occurs
    - Policies are executed
    
    Kept for consistency with other modules.
  EOT
  type = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where the APIM service is deployed.
    
    Must match the APIM service resource group.
    Typically the hub resource group for centralized management.
    
    Example: "jc-default-hub-rg"
    
    The API definition is a child resource of APIM and
    exists within the same resource group.
  EOT
  type = string
  default = ""
}

variable "apim-name" {
  description = <<-EOT
    Name of the Azure API Management service instance.
    
    This is the parent APIM service where the API will be created.
    Taken from the APIM module output.
    
    Example: "jc-default-hub-apimanager"
    
    The API becomes accessible at:
    https://<apim-name>.azure-api.net/<path>
    or via custom domains configured on APIM.
    
    Multiple APIs can be created under a single APIM instance
    for different backend services or environments.
  EOT
  type = string
  default = ""
}

variable "display-name" {
  description = <<-EOT
    Display name for the API shown in Azure Portal and developer portal.
    
    This is the human-readable name displayed to:
    - Administrators in Azure Portal
    - Developers in the API developer portal
    - API consumers in documentation
    
    Use descriptive, user-friendly names:
    - "Root API" for main routing
    - "Backend Services API" for internal services
    - "Admin API v1" for versioned APIs
    
    Can include spaces and special characters.
    Can be changed without recreating the API.
    
    Example: "Root API" or "Conference Services API"
  EOT
  type = string
  default = ""
}

variable "path" {
  description = <<-EOT
    Base URL path for the API in APIM.
    
    This path prefix is prepended to all operations under this API.
    
    Path behavior:
    - Empty string "" = API operations use root path
      Example: API operation "/api/users" → https://apim.com/api/users
    
    - With path "v1" = All operations prefixed
      Example: API operation "/api/users" → https://apim.com/v1/api/users
    
    Common patterns:
    - "" (empty) = Root level routing (no prefix)
    - "v1", "v2" = API versioning
    - "internal", "external" = Separate public/private APIs
    - "admin", "client" = Different consumer types
    
    Path is visible to API consumers and affects the public API contract.
    
    In this infrastructure: path = "" (root level)
    Operations define their own full paths like "/api/service-name/*"
  EOT
  type = string
  default = ""
}

variable "protocols" {
  description = <<-EOT
    List of protocols supported by the API.
    
    Available protocols:
    - "http": Allow HTTP (port 80) requests
    - "https": Allow HTTPS (port 443) requests
    
    Protocol considerations:
    - ["https"] only = Force secure connections (RECOMMENDED for production)
    - ["http", "https"] = Allow both (flexibility but less secure)
    - ["http"] only = Not recommended except for internal/dev APIs
    
    Typical configuration:
    - Production: ["https"] to enforce encryption
    - Development: ["http", "https"] for testing flexibility
    
    The Application Gateway in this infrastructure handles SSL termination,
    so APIM receives HTTPS from the gateway and can route to backends
    via HTTP or HTTPS based on backend configuration.
    
    Example: ["http", "https"]
  EOT
  type = list(string)
}

variable "revision" {
  description = <<-EOT
    API revision number for change management.
    
    Revisions enable non-breaking API changes:
    - Each revision is a separate version of the API configuration
    - Multiple revisions can exist simultaneously
    - Clients can target specific revisions if needed
    - Useful for testing changes before making them current
    
    Revision workflow:
    1. Create new revision (e.g., "2")
    2. Test the new revision at: /api-name;rev=2/operation
    3. When ready, make it current
    4. Old revision remains accessible for backward compatibility
    
    Revision vs Version:
    - Revision = Internal change tracking (same API contract)
    - Version = Major API changes (different paths like /v1, /v2)
    
    Format: String number "1", "2", "3", etc.
    
    Default: "1" for initial API creation
    
    In practice: Most APIs stay on revision "1" unless using
    APIM's revision management features.
    
    Example: "1"
  EOT
  type = string
}