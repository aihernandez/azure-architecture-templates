using '../main.bicep'

param namePrefix = 'reactdemo'
param location = 'eastus2'
param sqlAdminObjectId = readEnvironmentVariable('SQL_ENTRA_ADMIN_OBJECT_ID')
param sqlAdminName = 'REPLACE-SQL-ADMIN-GROUP'
param emailDataLocation = 'United States'
param phase = 'foundation'
