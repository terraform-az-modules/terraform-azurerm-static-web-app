##-----------------------------------------------------------------------------
## Naming convention
##-----------------------------------------------------------------------------
variable "custom_name" {
  type        = string
  default     = null
  description = "Override default naming convention"
}

variable "resource_position_prefix" {
  type        = bool
  default     = true
  description = <<EOT
Controls the placement of the resource type keyword (e.g., "vnet", "ddospp") in the resource name.

- If true, the keyword is prepended: "stapp-core-dev".
- If false, the keyword is appended: "core-dev-stapp".

This helps maintain naming consistency based on organizational preferences.
EOT
}

##-----------------------------------------------------------------------------
## Labels
##-----------------------------------------------------------------------------
variable "name" {
  type        = string
  default     = null
  description = "Name  (e.g. `app` or `cluster`)."
}

variable "location" {
  type        = string
  default     = null
  description = "The location/region where the Static Web App is created. Changing this forces a new resource to be created."
}

variable "environment" {
  type        = string
  default     = null
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "managedby" {
  type        = string
  default     = "terraform-az-modules"
  description = "ManagedBy, eg 'terraform-az-modules'."
}

variable "label_order" {
  type        = list(string)
  default     = ["name", "environment", "location"]
  description = "The order of labels used to construct resource names or tags. If not specified, defaults to ['name', 'environment', 'location']."
}

variable "repository" {
  type        = string
  default     = "https://github.com/terraform-az-modules/terraform-azurerm-static-web-app"
  description = "Terraform current module repo"

  validation {
    # regex(...) fails if it cannot find a match
    condition     = can(regex("^https://", var.repository))
    error_message = "The module-repo value must be a valid Git repo link."
  }
}

variable "deployment_mode" {
  type        = string
  default     = "terraform"
  description = "Specifies how the infrastructure/resource is deployed"
}

variable "extra_tags" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Variable to pass extra tags."
}

##-----------------------------------------------------------------------------
## Global Variables
##-----------------------------------------------------------------------------
variable "enable" {
  type        = bool
  default     = true
  description = "Set to false to prevent the module from creating any resources."
}

variable "resource_group_name" {
  type        = string
  default     = ""
  description = "A container that holds related resources for an Azure solution"
}

##-----------------------------------------------------------------------------
## Static Web App
##-----------------------------------------------------------------------------
variable "sku_tier" {
  type        = string
  default     = "Free"
  description = "SKU tier for the Static Web App. Possible values are `Free` and `Standard`."

  validation {
    condition     = contains(["Free", "Standard"], var.sku_tier)
    error_message = "The `sku_tier` value must be `Free` or `Standard`."
  }
}

variable "sku_size" {
  type        = string
  default     = "Free"
  description = "SKU size for the Static Web App. Possible values are `Free` and `Standard`."

  validation {
    condition     = contains(["Free", "Standard"], var.sku_size)
    error_message = "The `sku_size` value must be `Free` or `Standard`."
  }
}

variable "preview_environments_enabled" {
  type        = bool
  default     = true
  description = "Whether preview (staging) environments are enabled for the Static Web App."
}

variable "public_network_access_enabled" {
  type        = bool
  default     = false
  description = "Whether enable public access for the Static Web App."
}

variable "configuration_file_changes_enabled" {
  type        = bool
  default     = true
  description = "Whether `staticwebapp.config.json` file changes can update runtime configuration of the Static Web App."
}

variable "app_settings" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Application settings for the Static Web App. See https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/static_web_app#app_settings"
}

variable "basic_auth" {
  type = object({
    password     = string
    environments = string
  })
  default     = null
  sensitive   = true
  description = "Basic authentication block for the Static Web App. `environments` must be one of `AllEnvironments` or `StagingEnvironments`."

  validation {
    condition     = var.basic_auth == null || try(contains(["AllEnvironments", "StagingEnvironments"], var.basic_auth.environments), false)
    error_message = "When `basic_auth` is set, `environments` must be `AllEnvironments` or `StagingEnvironments`."
  }
}

##-----------------------------------------------------------------------------
## Application Insights
##-----------------------------------------------------------------------------
variable "app_insights_id" {
  type        = string
  default     = null
  description = "ID of the existing Application Insights resource to use. Required when `app_insights_api_key_enable` is true."

  validation {
    condition     = var.app_insights_id == null || can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft.Insights/components/[^/]+$", var.app_insights_id))
    error_message = "app_insights_id must be an Application Insights resource ID (/subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Insights/components/<name>)."
  }
}

variable "read_permissions" {
  type        = list(string)
  default     = ["aggregate", "api", "draft", "extendqueries", "search"]
  nullable    = false
  description = "Read permissions of the Application Insights API key. Any of `agentconfig`, `aggregate`, `api`, `draft`, `extendqueries`, `search`."

  validation {
    condition     = alltrue([for p in var.read_permissions : contains(["agentconfig", "aggregate", "api", "draft", "extendqueries", "search"], p)])
    error_message = "read_permissions may contain agentconfig, aggregate, api, draft, extendqueries and search only."
  }
}

variable "app_insights_instrumentation_key" {
  type        = string
  default     = null
  sensitive   = true
  description = "Instrumentation key of Application Insights"
}

variable "app_insights_connection_string" {
  type        = string
  default     = null
  sensitive   = true
  description = "Connection string of App Insights"
}

variable "application_insights_enabled" {
  type        = bool
  default     = true
  description = "Enable Application Insights integration"
}

variable "app_insights_api_key_enable" {
  type        = bool
  default     = false
  description = "Enable creation of Application Insights API Key. Needs `app_insights_id`."

  validation {
    condition     = !var.enable || !var.app_insights_api_key_enable || var.app_insights_id != null
    error_message = "app_insights_api_key_enable = true needs app_insights_id."
  }
}

##-----------------------------------------------------------------------------
## Standard interfaces (Azure module standard items 3 to 7)
##-----------------------------------------------------------------------------
variable "lock" {
  type = object({
    kind = string
    name = optional(string, null)
  })
  default     = null
  description = <<DESCRIPTION
Management lock on the Static Web App. Default `null` (no lock).

- `kind` - (Required) `CanNotDelete` or `ReadOnly`.
- `name` - (Optional) Lock name. Defaults to `lock-<kind>`.
DESCRIPTION

  validation {
    condition     = var.lock == null || contains(["CanNotDelete", "ReadOnly"], try(var.lock.kind, ""))
    error_message = "lock.kind must be CanNotDelete or ReadOnly."
  }
}

variable "role_assignments" {
  type = map(object({
    role_definition_id_or_name             = string
    principal_id                           = string
    description                            = optional(string, null)
    skip_service_principal_aad_check       = optional(bool, false)
    condition                              = optional(string, null)
    condition_version                      = optional(string, null)
    delegated_managed_identity_resource_id = optional(string, null)
    principal_type                         = optional(string, null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Azure RBAC role assignments on the Static Web App, keyed by any static name.

- `role_definition_id_or_name` - (Required) Role definition ID (`/providers/Microsoft.Authorization/roleDefinitions/...`) or built-in role name, e.g. `Reader`.
- `principal_id` - (Required) Object ID of the user, group or service principal.
- `description` - (Optional) Description of the assignment.
- `skip_service_principal_aad_check` - (Optional) Skip the Entra ID check for a new service principal. Default `false`.
- `condition` - (Optional) ABAC condition.
- `condition_version` - (Optional) Condition version, `2.0`.
- `delegated_managed_identity_resource_id` - (Optional) Delegated managed identity resource ID (cross tenant).
- `principal_type` - (Optional) `User`, `Group` or `ServicePrincipal`.
DESCRIPTION

  validation {
    condition     = alltrue([for k, v in var.role_assignments : v.principal_type == null || contains(["User", "Group", "ServicePrincipal"], coalesce(v.principal_type, "User"))])
    error_message = "role_assignments[*].principal_type must be User, Group or ServicePrincipal."
  }

  validation {
    condition     = alltrue([for k, v in var.role_assignments : v.condition_version == null || v.condition_version == "2.0"])
    error_message = "role_assignments[*].condition_version must be 2.0."
  }

  validation {
    condition     = alltrue([for k, v in var.role_assignments : can(regex("(?i)^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", v.principal_id))])
    error_message = "role_assignments[*].principal_id must be an object ID (UUID)."
  }
}

variable "diagnostic_settings" {
  type = map(object({
    name                                     = optional(string, null)
    log_categories                           = optional(set(string), [])
    log_groups                               = optional(set(string), [])
    metric_categories                        = optional(set(string), ["AllMetrics"])
    log_analytics_destination_type           = optional(string, "Dedicated")
    workspace_resource_id                    = optional(string, null)
    storage_account_resource_id              = optional(string, null)
    event_hub_authorization_rule_resource_id = optional(string, null)
    event_hub_name                           = optional(string, null)
    marketplace_partner_resource_id          = optional(string, null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Diagnostic settings for the Static Web App, keyed by any static name. Each needs at least one destination.

- `name` - (Optional) Setting name. Defaults to a name built from the key and the module name.
- `log_categories` - (Optional) Log categories. Default `[]`.
- `log_groups` - (Optional) Log category groups, `allLogs` or `audit`. Default `[]`, the same as the older `log_enabled = false`.
- `metric_categories` - (Optional) Metric categories. Default `["AllMetrics"]`.
- `log_analytics_destination_type` - (Optional) `Dedicated` (resource specific tables) or `AzureDiagnostics`. Default `Dedicated`.
- `workspace_resource_id` - (Optional) Log Analytics workspace ID.
- `storage_account_resource_id` - (Optional) Storage account ID.
- `event_hub_authorization_rule_resource_id` - (Optional) Event Hub namespace authorization rule ID.
- `event_hub_name` - (Optional) Event Hub name. Defaults to one per category when unset.
- `marketplace_partner_resource_id` - (Optional) Marketplace partner solution ID.
DESCRIPTION

  validation {
    condition = alltrue([for k, v in var.diagnostic_settings :
      v.workspace_resource_id != null || v.storage_account_resource_id != null || v.event_hub_authorization_rule_resource_id != null || v.marketplace_partner_resource_id != null
    ])
    error_message = "Each diagnostic_settings entry needs a workspace, storage account, event hub or marketplace partner destination."
  }

  validation {
    condition     = alltrue([for k, v in var.diagnostic_settings : contains(["Dedicated", "AzureDiagnostics"], v.log_analytics_destination_type)])
    error_message = "diagnostic_settings[*].log_analytics_destination_type must be Dedicated or AzureDiagnostics."
  }

  validation {
    condition     = alltrue([for k, v in var.diagnostic_settings : alltrue([for g in v.log_groups : contains(["allLogs", "audit"], g)])])
    error_message = "diagnostic_settings[*].log_groups may contain allLogs and audit only."
  }

  validation {
    condition = alltrue([for k, v in var.diagnostic_settings :
      (v.workspace_resource_id == null || can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft.OperationalInsights/workspaces/[^/]+$", v.workspace_resource_id))) &&
      (v.storage_account_resource_id == null || can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft.Storage/storageAccounts/[^/]+$", v.storage_account_resource_id))) &&
      (v.event_hub_authorization_rule_resource_id == null || can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft.EventHub/namespaces/[^/]+/authorizationRules/[^/]+$", v.event_hub_authorization_rule_resource_id)))
    ])
    error_message = "diagnostic_settings[*]: workspace_resource_id, storage_account_resource_id and event_hub_authorization_rule_resource_id must be Log Analytics workspace, storage account and Event Hub namespace authorization rule resource IDs."
  }
}

variable "private_endpoints" {
  type = map(object({
    name                            = optional(string, null)
    subnet_resource_id              = string
    private_dns_zone_group_name     = optional(string, "default")
    private_dns_zone_resource_ids   = optional(set(string), [])
    private_service_connection_name = optional(string, null)
    network_interface_name          = optional(string, null)
    location                        = optional(string, null)
    resource_group_name             = optional(string, null)
    tags                            = optional(map(string), null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Private endpoints on the Static Web App (subresource `staticSites`), keyed by any static name. Private endpoints need `sku_tier = "Standard"`.

- `name` - (Optional) Endpoint name. Defaults to a name built from the key and the module name.
- `subnet_resource_id` - (Required) Subnet for the endpoint.
- `private_dns_zone_group_name` - (Optional) DNS zone group name. Default `default`.
- `private_dns_zone_resource_ids` - (Optional) Private DNS zone IDs (`privatelink.<partition>.azurestaticapps.net`). Used when `private_endpoints_manage_dns_zone_group` is true.
- `private_service_connection_name` - (Optional) Connection name. Defaults to `psc-<endpoint name>`.
- `network_interface_name` - (Optional) Custom NIC name.
- `location` - (Optional) Endpoint region. Defaults to `location`.
- `resource_group_name` - (Optional) Endpoint resource group. Defaults to `resource_group_name`.
- `tags` - (Optional) Tags. Defaults to the module tags.
DESCRIPTION

  validation {
    condition     = length(var.private_endpoints) == 0 || var.sku_tier == "Standard"
    error_message = "private_endpoints need sku_tier = Standard."
  }

  validation {
    condition = alltrue([for k, v in var.private_endpoints :
      can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", v.subnet_resource_id)) &&
      alltrue([for z in v.private_dns_zone_resource_ids : can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft.Network/privateDnsZones/[^/]+$", z))])
    ])
    error_message = "private_endpoints[*].subnet_resource_id must be a subnet resource ID and private_dns_zone_resource_ids must be private DNS zone resource IDs."
  }
}

variable "private_endpoints_manage_dns_zone_group" {
  type        = bool
  default     = true
  nullable    = false
  description = "Whether the module manages the private DNS zone group of each private endpoint. Set false when Azure Policy manages the DNS records."
}

variable "managed_identities" {
  type = object({
    system_assigned            = optional(bool, false)
    user_assigned_resource_ids = optional(set(string), [])
  })
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Managed identities for the Static Web App. When this asks for no identity (the default), the deprecated `identity` input decides, which keeps the system assigned identity the module has always set.

- `system_assigned` - (Optional) Turn on the system assigned identity. Default `false`.
- `user_assigned_resource_ids` - (Optional) User assigned identity IDs to attach. Default `[]`.

A Static Web App takes one identity type, so set either `system_assigned` or `user_assigned_resource_ids`, not both.
DESCRIPTION

  validation {
    condition     = !(var.managed_identities.system_assigned && length(var.managed_identities.user_assigned_resource_ids) > 0)
    error_message = "A Static Web App takes one identity type: set managed_identities.system_assigned or managed_identities.user_assigned_resource_ids, not both."
  }

  validation {
    condition     = alltrue([for id in var.managed_identities.user_assigned_resource_ids : can(regex("(?i)^/subscriptions/[0-9a-f-]{36}/resourceGroups/[^/]+/providers/Microsoft.ManagedIdentity/userAssignedIdentities/[^/]+$", id))])
    error_message = "managed_identities.user_assigned_resource_ids must be user assigned identity resource IDs."
  }
}
