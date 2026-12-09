##-----------------------------------------------------------------------------
## Unit tests with a mocked azurerm provider. No Azure credentials needed.
## Run: terraform init -backend=false && terraform test -test-directory=tests/unit
##-----------------------------------------------------------------------------
mock_provider "azurerm" {
  mock_resource "azurerm_static_web_app" {
    defaults = {
      id                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Web/staticSites/stapp-core-dev"
      default_host_name = "stapp-core-dev.azurestaticapps.net"
    }
  }
}

variables {
  name                = "core"
  environment         = "dev"
  location            = "centralus"
  resource_group_name = "rg-core-dev"
}

# Every optional input at its default.
run "defaults" {
  command = plan

  assert {
    condition     = length(azurerm_static_web_app.main) == 1
    error_message = "The Static Web App is created by default."
  }

  assert {
    condition     = azurerm_static_web_app.main[0].sku_tier == "Free" && azurerm_static_web_app.main[0].sku_size == "Free"
    error_message = "Default SKU is Free."
  }

  assert {
    condition     = azurerm_static_web_app.main[0].public_network_access_enabled == false
    error_message = "Public network access is off by default."
  }

  assert {
    condition     = azurerm_static_web_app.main[0].identity[0].type == "SystemAssigned"
    error_message = "A system-assigned identity is set by default."
  }

  assert {
    condition     = startswith(azurerm_static_web_app.main[0].name, "stapp-")
    error_message = "resource_position_prefix = true puts the stapp keyword first."
  }

  assert {
    condition     = length(azurerm_static_web_app.main[0].basic_auth) == 0
    error_message = "No basic auth by default."
  }

  assert {
    condition     = length(azurerm_private_endpoint.pep) == 0 && length(azurerm_monitor_diagnostic_setting.swa_diag) == 0 && length(azurerm_application_insights_api_key.read_telemetry) == 0
    error_message = "Private endpoint, diagnostic setting and API key are off by default."
  }
}

# Private endpoint, diagnostics (the enabled_metric block that sets the azurerm 4.31.0 floor),
# Application Insights settings, API key and basic auth.
run "all_features" {
  command = plan

  variables {
    sku_tier                         = "Standard"
    sku_size                         = "Standard"
    enable_private_endpoint          = true
    private_endpoint_subnet_id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/sub3"
    private_dns_zone_ids             = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/privateDnsZones/privatelink.azurestaticapps.net"]
    enable_diagnostic                = true
    log_enabled                      = true
    log_analytics_workspace_id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.OperationalInsights/workspaces/log-core-dev"
    app_insights_api_key_enable      = true
    app_insights_id                  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Insights/components/appi-core-dev"
    app_insights_instrumentation_key = "00000000-0000-0000-0000-000000000001"
    app_insights_connection_string   = "InstrumentationKey=00000000-0000-0000-0000-000000000001"
    app_settings                     = { EXTRA = "1" }
    basic_auth = {
      password     = "Str0ng-Pass@123"
      environments = "StagingEnvironments"
    }
  }

  assert {
    condition     = length(azurerm_private_endpoint.pep) == 1
    error_message = "Private endpoint is created when enabled."
  }

  assert {
    condition     = azurerm_private_endpoint.pep[0].private_service_connection[0].subresource_names[0] == "staticSites"
    error_message = "Private endpoint targets the staticSites subresource."
  }

  assert {
    condition     = length(azurerm_private_endpoint.pep[0].private_dns_zone_group) == 1
    error_message = "A DNS zone group is added when private_dns_zone_ids is set."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.swa_diag) == 1
    error_message = "Diagnostic setting is created when enabled."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.swa_diag[0].enabled_metric) == 1 && length(azurerm_monitor_diagnostic_setting.swa_diag[0].enabled_log) == 1
    error_message = "Diagnostic setting sends AllMetrics and allLogs."
  }

  assert {
    condition     = length(azurerm_application_insights_api_key.read_telemetry) == 1
    error_message = "API key is created when enabled."
  }

  assert {
    condition     = azurerm_static_web_app.main[0].app_settings["APPLICATIONINSIGHTS_CONNECTION_STRING"] == "InstrumentationKey=00000000-0000-0000-0000-000000000001" && azurerm_static_web_app.main[0].app_settings["EXTRA"] == "1"
    error_message = "Application Insights settings are merged with app_settings."
  }

  assert {
    condition     = length(azurerm_static_web_app.main[0].basic_auth) == 1
    error_message = "Basic auth is set when basic_auth is given."
  }
}

run "name_suffix" {
  command = plan

  variables {
    resource_position_prefix = false
  }

  assert {
    condition     = endswith(azurerm_static_web_app.main[0].name, "-stapp")
    error_message = "resource_position_prefix = false puts the stapp keyword last."
  }
}

run "disabled" {
  command = plan

  variables {
    enable                      = false
    enable_private_endpoint     = true
    enable_diagnostic           = true
    app_insights_api_key_enable = true
  }

  assert {
    condition     = length(azurerm_static_web_app.main) == 0 && length(azurerm_private_endpoint.pep) == 0 && length(azurerm_monitor_diagnostic_setting.swa_diag) == 0 && length(azurerm_application_insights_api_key.read_telemetry) == 0
    error_message = "enable = false creates nothing."
  }

  assert {
    condition     = output.static_web_app_id == null && output.static_web_app_name == null && length(output.static_web_app_identity) == 0
    error_message = "Outputs are empty when the module is disabled."
  }
}

run "invalid_sku" {
  command = plan

  variables {
    sku_tier = "Premium"
  }

  expect_failures = [var.sku_tier]
}
