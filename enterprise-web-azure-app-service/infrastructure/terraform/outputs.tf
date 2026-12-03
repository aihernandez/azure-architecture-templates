output "web_app_default_hostname" {
  description = "The Web App default hostname; no application has been deployed."
  value       = azurerm_linux_web_app.web.default_hostname
}
output "sql_server_id" {
  description = "SQL server reachable through private endpoint after authorized deployment and data-plane grants."
  value       = azurerm_mssql_server.sql.id
}
output "key_vault_id" {
  value = azurerm_key_vault.vault.id
}
