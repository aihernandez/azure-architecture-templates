using '../main.bicep'

param namePrefix = 'reactdemo'
param location = 'eastus2'
param sqlAdminObjectId = readEnvironmentVariable('SQL_ENTRA_ADMIN_OBJECT_ID')
param sqlAdminName = 'REPLACE-SQL-ADMIN-GROUP'
param emailDataLocation = 'United States'
param phase = 'workloads'
param workload = {
  apiImage: 'identity-api:replace'
  webImage: 'identity-web:replace'
  emailRoleDefinitionGuid: readEnvironmentVariable('ACS_EMAIL_ROLE_DEFINITION_GUID')
  emailSender: 'donotreply@example.invalid'
  knownProxyNetworks: ['192.0.2.1/32']
}
