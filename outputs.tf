##-----------------------------------------------------------------------------
## Outputs
##-----------------------------------------------------------------------------
output "static_web_app_id" {
  description = "Id of the Static Web App"
  value       = length(azurerm_static_web_app.main) > 0 ? azurerm_static_web_app.main[0].id : null
}

output "static_web_app_name" {
  description = "Name of the Static Web App"
  value       = length(azurerm_static_web_app.main) > 0 ? azurerm_static_web_app.main[0].name : null
}

output "static_web_app_default_host_name" {
  description = "The default host name associated with the Static Web App"
  value       = length(azurerm_static_web_app.main) > 0 ? azurerm_static_web_app.main[0].default_host_name : null
}

output "static_web_app_api_key" {
  description = "The API key of the Static Web App used by deployment automation. Sensitive."
  value       = length(azurerm_static_web_app.main) > 0 ? azurerm_static_web_app.main[0].api_key : null
  sensitive   = true
}

output "static_web_app_identity" {
  value = length(azurerm_static_web_app.main) > 0 ? [
    for id in azurerm_static_web_app.main[0].identity : {
      principal_id = id.principal_id
      type         = id.type
    }
  ] : []
  description = "Managed identity info for the Static Web App (empty if not created)"
}

output "resource_id" {
  description = "The ID of the Static Web App, or null when the module is disabled."
  value       = try(azurerm_static_web_app.main[0].id, null)
}

output "name" {
  description = "The name of the Static Web App, or null when the module is disabled."
  value       = try(azurerm_static_web_app.main[0].name, null)
}

output "resource" {
  description = "The whole Static Web App object. Sensitive because it holds `api_key`, `basic_auth` and `app_settings`."
  value       = try(azurerm_static_web_app.main[0], null)
  sensitive   = true
}

output "private_endpoints" {
  description = "The private endpoints created from `private_endpoints`, keyed like the input."
  value       = azurerm_private_endpoint.this
}

output "app_insights_api_key" {
  description = "The read API key created when `app_insights_api_key_enable` is true, or null. Sensitive."
  value       = try(azurerm_application_insights_api_key.read_telemetry[0].api_key, null)
  sensitive   = true
}
