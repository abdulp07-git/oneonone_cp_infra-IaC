# ==========================================
# Azure Front Door Spoke Outputs
# ==========================================
# Currently no outputs are defined for this module.
#
# The module creates the following resources:
# - Origin Group: Manages health and load balancing
# - Origin: Connects to storage via private link
# - Rule Set: Contains 7 caching rules
# - Route: Maps paths to origin with caching
#
# Potential outputs that could be added:
# - Origin group ID: For monitoring and diagnostics
# - Origin ID: For health check configuration
# - Route ID: For route management and updates
# - Rule set ID: For rule modifications
#
# Access Pattern:
# Users access content via Front Door endpoint (created in hub):
# https://<frontdoor-endpoint>.azurefd.net/<environment>/<path>
#
# Example URLs:
# - https://jc-fd.azurefd.net/dev/images/logo.png
# - https://jc-fd.azurefd.net/uat/videos/demo.mp4
# - https://jc-fd.azurefd.net/dev/documents/manual.pdf?download=true
#
# The Front Door endpoint URL is available from hub module output:
# module.azure_hub_frontdoor.frontdoor_endpoint_id
# ==========================================