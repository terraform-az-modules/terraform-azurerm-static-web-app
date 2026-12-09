##-----------------------------------------------------------------------------
## Deprecated variables. They keep working; each one is removed in the next
## major release. Use the input named in the description.
##-----------------------------------------------------------------------------

variable "identity" {
  type = object({
    type         = string
    identity_ids = optional(list(string), [])
  })
  default = {
    type         = "SystemAssigned"
    identity_ids = []
  }
  description = "DEPRECATED: use `managed_identities`. Identity block of the Static Web App: `type` is `SystemAssigned` or `UserAssigned` (a Static Web App takes one type), `identity_ids` the user assigned identity IDs. Used only while `managed_identities` asks for no identity; `null` sets no identity. Removed in the next major release."

  validation {
    condition     = var.identity == null || contains(["SystemAssigned", "UserAssigned"], try(var.identity.type, ""))
    error_message = "identity.type must be SystemAssigned or UserAssigned."
  }
}

variable "enable_private_endpoint" {
  type        = bool
  default     = false
  description = "DEPRECATED: use `private_endpoints`. Creates one private endpoint for the Static Web App in `private_endpoint_subnet_id`. Removed in the next major release."
}

variable "private_endpoint_subnet_id" {
  type        = string
  default     = null
  description = "DEPRECATED: use `private_endpoints[*].subnet_resource_id`. Subnet ID for the private endpoint created by `enable_private_endpoint`. Removed in the next major release."
}

variable "private_dns_zone_ids" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "DEPRECATED: use `private_endpoints[*].private_dns_zone_resource_ids`. Private DNS zone IDs for the private endpoint created by `enable_private_endpoint`. Removed in the next major release."
}

variable "enable_diagnostic" {
  type        = bool
  default     = false
  description = "DEPRECATED: use `diagnostic_settings`. Creates one diagnostic setting for the Static Web App that sends to `log_analytics_workspace_id` or `storage_account_id`. Removed in the next major release."
}

variable "storage_account_id" {
  type        = string
  default     = null
  description = "DEPRECATED: use `diagnostic_settings[*].storage_account_resource_id`. Storage account for the setting created by `enable_diagnostic`. Removed in the next major release."
}

variable "log_analytics_workspace_id" {
  type        = string
  default     = null
  description = "DEPRECATED: use `diagnostic_settings[*].workspace_resource_id`. Log Analytics workspace for the setting created by `enable_diagnostic`. Removed in the next major release."
}

variable "log_enabled" {
  type        = bool
  default     = false
  description = "DEPRECATED: use `diagnostic_settings[*].log_groups`. Sends the `allLogs` group in the setting created by `enable_diagnostic`. Removed in the next major release."
}

variable "metric_enabled" {
  type        = bool
  default     = true
  description = "DEPRECATED: use `diagnostic_settings[*].metric_categories`. Sends `AllMetrics` in the setting created by `enable_diagnostic`. Removed in the next major release."
}
