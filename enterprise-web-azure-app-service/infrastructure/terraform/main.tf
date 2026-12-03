data "azurerm_resource_group" "target" {
  name = var.resource_group_name
}

locals {
  location = var.location
  tags     = var.tags
}

resource "azurerm_service_plan" "web" {
  name                = "${var.name_prefix}-plan"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = local.location
  os_type             = "Linux"
  sku_name            = var.app_service_plan_sku
  tags                = local.tags
}

resource "azurerm_log_analytics_workspace" "logs" {
  name                = "${var.name_prefix}-logs"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = local.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

resource "azurerm_application_insights" "insights" {
  name                = "${var.name_prefix}-insights"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = local.location
  application_type    = "web"
  workspace_id        = azurerm_log_analytics_workspace.logs.id
  tags                = local.tags
}

resource "azurerm_linux_web_app" "web" {
  name                                           = "${var.name_prefix}-web"
  resource_group_name                            = data.azurerm_resource_group.target.name
  location                                       = local.location
  service_plan_id                                = azurerm_service_plan.web.id
  https_only                                     = true
  virtual_network_subnet_id                      = azurerm_subnet.integration.id
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false
  identity { type = "SystemAssigned" }
  site_config {
    minimum_tls_version    = "1.2"
    ftps_state             = "Disabled"
    always_on              = true
    vnet_route_all_enabled = false
    application_stack { dotnet_version = "10.0" }
  }
  auth_settings_v2 {
    auth_enabled           = true
    require_authentication = true
    unauthenticated_action = "Return401"
    default_provider       = "azureactivedirectory"
    require_https          = true
    active_directory_v2 {
      client_id            = var.entra_client_id
      tenant_auth_endpoint = "https://login.microsoftonline.com/${data.azurerm_client_config.current.tenant_id}/v2.0"
      allowed_audiences    = ["api://${var.entra_client_id}"]
    }
    login { token_store_enabled = false }
  }
  app_settings = {
    APPLICATIONINSIGHTS_CONNECTION_STRING = azurerm_application_insights.insights.connection_string
    ConnectionStrings__AppDatabase        = "Server=tcp:${azurerm_mssql_server.sql.fully_qualified_domain_name},1433;Database=${azurerm_mssql_database.db.name};Authentication=Active Directory Managed Identity;Encrypt=True;TrustServerCertificate=False;"
    KeyVault__VaultUri                    = azurerm_key_vault.vault.vault_uri
  }
  tags = local.tags
}

resource "azurerm_mssql_server" "sql" {
  name                = "${var.name_prefix}-sql"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = local.location
  version             = "12.0"
  azuread_administrator {
    login_username              = var.sql_entra_admin_name
    object_id                   = var.sql_entra_admin_object_id
    tenant_id                   = data.azurerm_client_config.current.tenant_id
    azuread_authentication_only = true
  }
  public_network_access_enabled = false
  minimum_tls_version           = "1.2"
  tags                          = local.tags
}

resource "azurerm_mssql_database" "db" {
  name      = "appdata"
  server_id = azurerm_mssql_server.sql.id
  sku_name  = var.sql_database_sku
  tags      = local.tags
}

resource "azurerm_key_vault" "vault" {
  name                          = "${var.name_prefix}-kv"
  resource_group_name           = data.azurerm_resource_group.target.name
  location                      = local.location
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = true
  purge_protection_enabled      = true
  soft_delete_retention_days    = 7
  public_network_access_enabled = false
  network_acls {
    default_action = "Deny"
    bypass         = "None"
  }
  tags = local.tags
}

data "azurerm_client_config" "current" {}

resource "azurerm_role_assignment" "web_secrets" {
  scope                = azurerm_key_vault.vault.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_web_app.web.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

output "web_principal_id" { value = azurerm_linux_web_app.web.identity[0].principal_id }
