##-----------------------------------------------------------------------------
## Standard interfaces (Azure module standard items 3 to 6).
## These sit next to the older flags (enable_private_endpoint,
## enable_diagnostic, ...), which keep working until the next major.
## All of them target the Static Web App.
##-----------------------------------------------------------------------------

##-----------------------------------------------------------------------------
## Management lock on the Static Web App
##-----------------------------------------------------------------------------
resource "azurerm_management_lock" "this" {
  count      = var.enable && var.lock != null ? 1 : 0
  name       = coalesce(var.lock.name, "lock-${var.lock.kind}")
  scope      = azurerm_static_web_app.main[0].id
  lock_level = var.lock.kind
  notes      = var.lock.kind == "CanNotDelete" ? "Cannot delete the resource or its child resources." : "Cannot delete or modify the resource or its child resources."

  depends_on = [
    azurerm_role_assignment.this,
    azurerm_monitor_diagnostic_setting.this,
    azurerm_monitor_diagnostic_setting.swa_diag,
    azurerm_private_endpoint.this,
    azurerm_private_endpoint.pep,
  ]
}

##-----------------------------------------------------------------------------
## Azure RBAC role assignments on the Static Web App
##-----------------------------------------------------------------------------
resource "azurerm_role_assignment" "this" {
  for_each = var.enable ? var.role_assignments : {}

  scope                                  = azurerm_static_web_app.main[0].id
  principal_id                           = each.value.principal_id
  role_definition_id                     = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? each.value.role_definition_id_or_name : null
  role_definition_name                   = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? null : each.value.role_definition_id_or_name
  condition                              = each.value.condition
  condition_version                      = each.value.condition_version
  description                            = each.value.description
  delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
  principal_type                         = each.value.principal_type
  skip_service_principal_aad_check       = each.value.skip_service_principal_aad_check
}

##-----------------------------------------------------------------------------
## Diagnostic settings on the Static Web App (any number, any destination)
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.enable ? var.diagnostic_settings : {}

  name                           = coalesce(each.value.name, var.resource_position_prefix ? format("diag-%s-stapp-%s", each.key, local.name) : format("%s-stapp-diag-%s", local.name, each.key))
  target_resource_id             = azurerm_static_web_app.main[0].id
  log_analytics_workspace_id     = each.value.workspace_resource_id
  log_analytics_destination_type = each.value.workspace_resource_id != null ? each.value.log_analytics_destination_type : null
  storage_account_id             = each.value.storage_account_resource_id
  eventhub_authorization_rule_id = each.value.event_hub_authorization_rule_resource_id
  eventhub_name                  = each.value.event_hub_name
  partner_solution_id            = each.value.marketplace_partner_resource_id

  dynamic "enabled_log" {
    for_each = each.value.log_categories
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = each.value.log_groups
    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metric_categories
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Private endpoints on the Static Web App
##-----------------------------------------------------------------------------
resource "azurerm_private_endpoint" "this" {
  for_each = var.enable ? var.private_endpoints : {}

  name                          = coalesce(each.value.name, var.resource_position_prefix ? format("pe-%s-stapp-%s", each.key, local.name) : format("%s-stapp-pe-%s", local.name, each.key))
  location                      = coalesce(each.value.location, var.location)
  resource_group_name           = coalesce(each.value.resource_group_name, var.resource_group_name)
  subnet_id                     = each.value.subnet_resource_id
  custom_network_interface_name = each.value.network_interface_name
  tags                          = coalesce(each.value.tags, module.labels.tags)

  private_service_connection {
    name                           = coalesce(each.value.private_service_connection_name, "psc-${coalesce(each.value.name, each.key)}")
    private_connection_resource_id = azurerm_static_web_app.main[0].id
    is_manual_connection           = false
    subresource_names              = ["staticSites"]
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_endpoints_manage_dns_zone_group && length(each.value.private_dns_zone_resource_ids) > 0 ? [1] : []
    content {
      name                 = each.value.private_dns_zone_group_name
      private_dns_zone_ids = each.value.private_dns_zone_resource_ids
    }
  }
}
