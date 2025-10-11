# ==========================================
# Azure Storage Container Outputs
# ==========================================
# Exports the container name for use in dependent modules.
#
# The container name is required by:
# - Azure Front Door spoke module: To configure origin path
# - Application deployment scripts: To upload content
# - Monitoring and diagnostics: To track container metrics
# - Backup and disaster recovery: To identify data locations
#
# Output Usage:
# The container name is used to construct:
# - CDN origin paths
# - Blob URLs
# - Upload destinations
# - Access policies
# ==========================================

output "name" {
  description = <<-EOT
    The name of the created blob container.
    
    This output is used by dependent modules and scripts:
    
    1. Azure Front Door Spoke Module:
       Uses this to configure the CDN origin path.
       
       Example:
       module "azure_spoke_frontdoor" {
         cdn_frontdoor_origin_path = module.container.name
         # Results in origin path: /jc-dev-static-assets
       }
       
       Front Door routes:
       https://cdn.domain.com/dev/* → 
       https://storage.blob.core.windows.net/jc-dev-static-assets/*
    
    2. Blob Upload Scripts:
       Used to construct the upload destination URL.
       
       Example (Azure CLI):
       CONTAINER_NAME=$(terraform output -raw container_name)
       az storage blob upload \
         --account-name jcdevstatcstorage82025 \
         --container-name $CONTAINER_NAME \
         --name images/logo.png \
         --file ./logo.png
    
    3. Application Configuration:
       Frontend apps reference this to construct blob URLs.
       
       Example (React app):
       const STORAGE_URL = `https://cdn.domain.com/dev/${containerName}/images/logo.png`
    
    4. CI/CD Pipelines:
       Deployment pipelines use this to upload build artifacts.
       
       Example (Azure DevOps):
       - task: AzureFileCopy@4
         inputs:
           SourcePath: 'build/**'
           azureSubscription: 'subscription'
           Destination: 'AzureBlob'
           storage: 'jcdevstatcstorage82025'
           ContainerName: $(terraform_container_name)
    
    5. Monitoring Queries:
       Filter storage metrics by container name.
       
       Example (Log Analytics):
       StorageBlobLogs
       | where AccountName == "jcdevstatcstorage82025"
       | where ContainerName == "jc-dev-static-assets"
       | summarize count() by OperationName
    
    URL Structure:
    The container name becomes part of the blob URL:
    https://<storage-account>.blob.core.windows.net/<container-name>/<blob-path>
    
    Example:
    https://jcdevstatcstorage82025.blob.core.windows.net/jc-dev-static-assets/images/logo.png
    
    Via Front Door CDN:
    https://cdn.domain.com/dev/images/logo.png
    (Front Door rewrites to storage account URL internally)
    
    Container Metadata:
    The name output can be used to query container properties:
    - Creation date
    - Last modified
    - Blob count
    - Total size
    - Access tier
    
    Cross-Environment Reference:
    Different environments have different container names:
    - Dev: "jc-dev-static-assets"
    - UAT: "jc-uat-static-assets"
    - Prod: "jc-prod-static-assets"
    
    Each routes through separate Front Door origins.
  EOT
  value = azurerm_storage_container.main.name
}