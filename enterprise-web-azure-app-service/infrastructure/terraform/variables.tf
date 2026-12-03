variable "resource_group_name" {
  type        = string
  description = "Existing Azure resource group. Must exist before plan."
}
variable "location" {
  type        = string
  description = "Azure region; verify SKU availability for chosen region."
  default     = "eastus"
}
variable "name_prefix" {
  type        = string
  description = "Unique, globally safe lower-case prefix (e.g. archwebx1234)."
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{5,13}$", var.name_prefix))
    error_message = "name_prefix must be 6-14 lower-case alphanumeric chars starting with a letter."
  }
}
variable "app_service_plan_sku" {
  type = string
}
variable "sql_database_sku" {
  type = string
}
variable "entra_client_id" {
  type        = string
  description = "Existing single-tenant API application registration; client obtains its own bearer token."
  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.entra_client_id))
    error_message = "entra_client_id must be a UUID."
  }
}
variable "sql_entra_admin_name" {
  type        = string
  description = "Existing Entra SQL administrator group display name."
  validation {
    condition     = length(trimspace(var.sql_entra_admin_name)) > 0
    error_message = "SQL administrator name must not be empty."
  }
}
variable "sql_entra_admin_object_id" {
  type        = string
  description = "Existing Entra SQL administrator group object ID in the deployment tenant."
  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.sql_entra_admin_object_id))
    error_message = "sql_entra_admin_object_id must be a UUID."
  }
}
variable "tags" {
  type    = map(string)
  default = { architecture = "enterprise-web", status = "illustrative" }
}
