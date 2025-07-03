resource "azurerm_api_management_api_operation" "operation" {
  for_each              = {for op in var.api_operations : op.name => op}
  operation_id          = each.value.name
  api_name              = var.api-name
  api_management_name   = var.apim-name
  resource_group_name   = var.resourcegroup
  display_name          = each.value.name
  method                = each.value.method
  url_template          = each.value.url
    response {
        status_code = 200
        description = "Successful response"
    }
}