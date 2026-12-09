##-----------------------------------------------------------------------------
## Standard interfaces (lock, role_assignments, diagnostic_settings,
## private_endpoints, managed_identities) with a mocked azurerm provider.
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

run "interfaces_off_by_default" {
  command = apply

  assert {
    condition     = length(azurerm_management_lock.this) == 0 && length(azurerm_role_assignment.this) == 0 && length(azurerm_monitor_diagnostic_setting.this) == 0 && length(azurerm_private_endpoint.this) == 0
    error_message = "No lock, role assignment, diagnostic setting or private endpoint by default."
  }

  assert {
    condition     = output.resource_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Web/staticSites/stapp-core-dev"
    error_message = "resource_id is the Static Web App ID."
  }

  assert {
    condition     = output.name == "stapp-core-dev-cus"
    error_message = "name is the Static Web App name."
  }

  assert {
    condition     = output.app_insights_api_key == null
    error_message = "No API key output when app_insights_api_key_enable is false."
  }
}

run "all_interfaces" {
  command = plan

  variables {
    sku_tier = "Standard"
    sku_size = "Standard"
    lock = {
      kind = "CanNotDelete"
    }
    role_assignments = {
      reader = {
        role_definition_id_or_name = "Reader"
        principal_id               = "11111111-1111-1111-1111-111111111111"
        principal_type             = "Group"
      }
      by_id = {
        role_definition_id_or_name = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/acdd72a7-3385-48ef-bd42-f606fba81ae7"
        principal_id               = "22222222-2222-2222-2222-222222222222"
      }
    }
    diagnostic_settings = {
      law = {
        workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.OperationalInsights/workspaces/log-core-dev"
      }
      storage = {
        storage_account_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Storage/storageAccounts/stcoredev"
        log_groups                  = ["allLogs"]
      }
    }
    private_endpoints = {
      pe1 = {
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/sub3"
        private_dns_zone_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/privateDnsZones/privatelink.azurestaticapps.net"]
      }
    }
    managed_identities = {
      system_assigned = true
    }
  }

  assert {
    condition     = azurerm_management_lock.this[0].lock_level == "CanNotDelete" && azurerm_management_lock.this[0].name == "lock-CanNotDelete"
    error_message = "Lock uses the given kind and the default name."
  }

  assert {
    condition     = azurerm_role_assignment.this["reader"].role_definition_name == "Reader"
    error_message = "A role name goes to role_definition_name."
  }

  assert {
    condition     = endswith(azurerm_role_assignment.this["by_id"].role_definition_id, "acdd72a7-3385-48ef-bd42-f606fba81ae7")
    error_message = "A role definition ID goes to role_definition_id."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this["law"].enabled_log) == 0 && length(azurerm_monitor_diagnostic_setting.this["law"].enabled_metric) == 1
    error_message = "Default diagnostic setting sends AllMetrics and no logs."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["law"].log_analytics_destination_type == "Dedicated"
    error_message = "Destination type defaults to Dedicated with a workspace."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this["storage"].enabled_log) == 1
    error_message = "log_groups adds an enabled_log block."
  }

  assert {
    condition     = azurerm_private_endpoint.this["pe1"].private_service_connection[0].subresource_names[0] == "staticSites" && length(azurerm_private_endpoint.this["pe1"].private_dns_zone_group) == 1
    error_message = "Private endpoint targets staticSites and gets a DNS zone group."
  }

  assert {
    condition     = azurerm_private_endpoint.this["pe1"].name == "pe-pe1-stapp-core-dev-cus"
    error_message = "Private endpoint default name is built from the key."
  }

  assert {
    condition     = azurerm_static_web_app.main[0].identity[0].type == "SystemAssigned"
    error_message = "managed_identities.system_assigned sets a system assigned identity."
  }
}

run "dns_zone_group_not_managed" {
  command = plan

  variables {
    sku_tier                                = "Standard"
    sku_size                                = "Standard"
    private_endpoints_manage_dns_zone_group = false
    private_endpoints = {
      pe1 = {
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/sub3"
        private_dns_zone_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/privateDnsZones/privatelink.azurestaticapps.net"]
      }
    }
  }

  assert {
    condition     = length(azurerm_private_endpoint.this["pe1"].private_dns_zone_group) == 0
    error_message = "No DNS zone group when private_endpoints_manage_dns_zone_group is false."
  }
}

run "user_assigned_only" {
  command = plan

  variables {
    managed_identities = {
      user_assigned_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-core-dev"]
    }
  }

  assert {
    condition     = azurerm_static_web_app.main[0].identity[0].type == "UserAssigned" && length(azurerm_static_web_app.main[0].identity[0].identity_ids) == 1
    error_message = "user_assigned_resource_ids sets a UserAssigned identity with those IDs."
  }
}

run "legacy_identity_null" {
  command = plan

  variables {
    identity = null
  }

  assert {
    condition     = length(azurerm_static_web_app.main[0].identity) == 0
    error_message = "identity = null sets no identity."
  }
}

run "api_key_output" {
  command = plan

  variables {
    app_insights_api_key_enable = true
    app_insights_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Insights/components/appi-core-dev"
  }

  assert {
    condition     = length(azurerm_application_insights_api_key.read_telemetry) == 1
    error_message = "API key is created when enabled."
  }
}

run "disabled_with_interfaces" {
  command = plan

  variables {
    enable   = false
    sku_tier = "Standard"
    lock     = { kind = "ReadOnly" }
    role_assignments = {
      reader = {
        role_definition_id_or_name = "Reader"
        principal_id               = "11111111-1111-1111-1111-111111111111"
      }
    }
    diagnostic_settings = {
      law = {
        workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.OperationalInsights/workspaces/log-core-dev"
      }
    }
    private_endpoints = {
      pe1 = {
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/sub3"
      }
    }
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 0 && length(azurerm_role_assignment.this) == 0 && length(azurerm_monitor_diagnostic_setting.this) == 0 && length(azurerm_private_endpoint.this) == 0
    error_message = "enable = false creates none of the interface resources."
  }

  assert {
    condition     = output.resource_id == null && output.name == null && output.app_insights_api_key == null
    error_message = "Outputs are null when disabled."
  }
}

run "invalid_lock_kind" {
  command = plan

  variables {
    lock = { kind = "Delete" }
  }

  expect_failures = [var.lock]
}

run "diagnostic_setting_without_destination" {
  command = plan

  variables {
    diagnostic_settings = {
      none = {}
    }
  }

  expect_failures = [var.diagnostic_settings]
}

run "private_endpoint_needs_standard" {
  command = plan

  variables {
    private_endpoints = {
      pe1 = {
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/sub3"
      }
    }
  }

  expect_failures = [var.private_endpoints]
}

run "invalid_principal_type" {
  command = plan

  variables {
    role_assignments = {
      bad = {
        role_definition_id_or_name = "Reader"
        principal_id               = "11111111-1111-1111-1111-111111111111"
        principal_type             = "Robot"
      }
    }
  }

  expect_failures = [var.role_assignments]
}

run "both_identity_types_rejected" {
  command = plan

  variables {
    managed_identities = {
      system_assigned            = true
      user_assigned_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-core-dev"]
    }
  }

  expect_failures = [var.managed_identities]
}

run "invalid_app_insights_id" {
  command = plan

  variables {
    app_insights_id = "not-an-id"
  }

  expect_failures = [var.app_insights_id]
}

run "api_key_without_app_insights_id" {
  command = plan

  variables {
    app_insights_api_key_enable = true
  }

  expect_failures = [var.app_insights_api_key_enable]
}

run "invalid_read_permission" {
  command = plan

  variables {
    read_permissions = ["api", "write"]
  }

  expect_failures = [var.read_permissions]
}

run "invalid_role_assignment_principal_id" {
  command = plan

  variables {
    role_assignments = {
      bad = {
        role_definition_id_or_name = "Reader"
        principal_id               = "not-a-uuid"
      }
    }
  }

  expect_failures = [var.role_assignments]
}

run "invalid_diagnostic_setting_workspace_id" {
  command = plan

  variables {
    diagnostic_settings = {
      bad = {
        workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Storage/storageAccounts/stcoredev"
      }
    }
  }

  expect_failures = [var.diagnostic_settings]
}

run "invalid_private_endpoint_subnet_id" {
  command = plan

  variables {
    sku_tier = "Standard"
    sku_size = "Standard"
    private_endpoints = {
      pe1 = {
        subnet_resource_id = "subnet-1"
      }
    }
  }

  expect_failures = [var.private_endpoints]
}

run "invalid_private_dns_zone_id" {
  command = plan

  variables {
    sku_tier = "Standard"
    sku_size = "Standard"
    private_endpoints = {
      pe1 = {
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/sub3"
        private_dns_zone_resource_ids = ["privatelink.azurestaticapps.net"]
      }
    }
  }

  expect_failures = [var.private_endpoints]
}

run "invalid_user_assigned_identity_id" {
  command = plan

  variables {
    managed_identities = {
      user_assigned_resource_ids = ["id-core-dev"]
    }
  }

  expect_failures = [var.managed_identities]
}
