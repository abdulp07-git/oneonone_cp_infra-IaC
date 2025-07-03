resource "azurerm_api_management_api_operation_policy" "policies" {
  for_each              = {for op in var.api_operations : op.name => op}
  api_name              = var.api-name
  api_management_name   = var.apim-name
  resource_group_name   = var.resourcegroup
  operation_id          = each.value.name
  xml_content           = file("${path.cwd}/../api-policies/${each.value.policy}")
}