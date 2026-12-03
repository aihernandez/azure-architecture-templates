using '../main.bicep'

param namePrefix = 'archwebrec01'
param location = 'eastus'
param appServicePlanSku = 'P1v3'
param sqlDatabaseSku = 'S0'
// Supplied at compile/deploy time; no identities are fabricated.
param entraClientId = readEnvironmentVariable('ENTRA_CLIENT_ID')
param sqlEntraAdminName = readEnvironmentVariable('SQL_ENTRA_ADMIN_NAME')
param sqlEntraAdminObjectId = readEnvironmentVariable('SQL_ENTRA_ADMIN_OBJECT_ID')
