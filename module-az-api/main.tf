# ==========================================
# Azure API Management API Resource
# ==========================================
# This module creates an API definition within Azure APIM that serves as:
# - The routing configuration for backend services
# - A container for API operations (endpoints)
# - The scope for applying API-level policies
# - The entry point for API consumers
#
# Architecture Context:
# This API definition acts as a routing table in the request flow:
#
# Internet → App Gateway (WAF, SSL termination) →
# APIM Gateway (this API routes requests) →
# Backend Service (NGINX Ingress) →
# AKS Pods
#
# API Hierarchy in APIM:
# APIM Service
#   └── API (this resource)
#       ├── Operation 1 (GET /api/users)
#       │   └── Operation Policy (auth, rate limit)
#       ├── Operation 2 (POST /api/users)
#       │   └── Operation Policy
#       └── API-level Policy (applies to all operations)
#
# Request Processing Flow:
# 1. Client sends: GET https://api.domain.com/api/users
# 2. App Gateway routes to APIM
# 3. APIM matches request to this API (based on path)
# 4. API routes to specific operation (GET /api/users)
# 5. Operation policy executes (auth, transform, etc.)
# 6. APIM forwards to backend via policy-defined URL
# 7. Backend processes and responds
# 8. APIM applies response policies
# 9. Response returned to client
#
# API Definition vs Operations:
# - This module creates the API container (routing rules, protocols)
# - Operations are created by module-az-api-operation (specific endpoints)
# - Policies are applied by module-az-api-operation-policy (business logic)
#
# Subscription Requirement:
# - subscription_required = false (no API key needed)
# - Suitable for public APIs or when auth is handled elsewhere
# - Set to true if you want APIM to manage API keys
# ==========================================

resource "azurerm_api_management_api" "api" {
  name                  = var.name
  resource_group_name   = var.resourcegroup
  api_management_name   = var.apim-name
  revision              = var.revision
  display_name          = var.display-name
  # Base path: URL prefix for all operations under this API
  # Empty string = no prefix (operations use their full paths)
  path                  = var.path
  # Supported protocols: HTTP and/or HTTPS
  # Allows clients to connect via either protocol
  protocols             = var.protocols
  # ==========================================
  # Subscription Configuration
  # ==========================================
  # subscription_required = false: No API key required
  # 
  # Subscription options:
  # - false (current): Open access, no APIM key needed
  #   Use when: Authentication handled by backend or other means
  # 
  # - true: Requires API subscription key in header
  #   Header: Ocp-Apim-Subscription-Key: <key>
  #   Use when: Want APIM to manage API access control
  #
  # In this infrastructure:
  # - Authentication handled by backend services (JWT tokens)
  # - APIM acts as gateway/router without key management
  # - Policies enforce backend forwarding and transformations
  subscription_required = false 
}