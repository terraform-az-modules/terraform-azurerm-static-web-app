##-----------------------------------------------------------------------------
## Locals
##-----------------------------------------------------------------------------
locals {
  name = var.custom_name != null ? var.custom_name : module.labels.id

  default_app_settings = var.application_insights_enabled ? {
    for k, v in {
      APPINSIGHTS_INSTRUMENTATIONKEY        = var.app_insights_instrumentation_key
      APPLICATIONINSIGHTS_CONNECTION_STRING = var.app_insights_connection_string
    } : k => v if v != null
  } : {}

  app_settings = merge(local.default_app_settings, var.app_settings)

  # managed_identities wins when it asks for any identity; otherwise the
  # deprecated identity input applies (SystemAssigned by default, as before).
  managed_identities_requested = var.managed_identities.system_assigned || length(var.managed_identities.user_assigned_resource_ids) > 0
  identity = local.managed_identities_requested ? {
    type         = var.managed_identities.system_assigned ? "SystemAssigned" : "UserAssigned"
    identity_ids = tolist(var.managed_identities.user_assigned_resource_ids)
  } : var.identity

  role_definition_resource_substring = "/providers/Microsoft.Authorization/roleDefinitions"
}
