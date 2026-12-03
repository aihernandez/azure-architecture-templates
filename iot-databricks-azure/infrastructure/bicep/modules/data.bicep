param name string
param location string
param tags object
param privateData bool
param postgresAdmin string
@secure()
param postgresPassword string
param vaultOperatorObjectId string
param networkId string
param postgresSubnetId string
param endpointSubnetId string
param blobDnsZoneId string
param databricksHostSubnet string
param databricksContainerSubnet string

resource accessConnector 'Microsoft.Databricks/accessConnectors@2024-05-01' = {
  name: '${name}-uc'
  location: location
  identity: { type: 'SystemAssigned' }
  tags: tags
}

resource workspace 'Microsoft.Databricks/workspaces@2024-05-01' = {
  name: '${name}-dbx'
  location: location
  sku: { name: 'premium' }
  tags: tags
  properties: {
    managedResourceGroupId: subscriptionResourceId('Microsoft.Resources/resourceGroups', '${name}-dbx-managed')
    publicNetworkAccess: 'Enabled'
    requiredNsgRules: 'AllRules'
    parameters: {
      customVirtualNetworkId: { value: networkId }
      customPublicSubnetName: { value: databricksHostSubnet }
      customPrivateSubnetName: { value: databricksContainerSubnet }
      enableNoPublicIp: { value: true }
    }
  }
}

resource lake 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: '${replace(name, '-', '')}lake'
  location: location
  kind: 'StorageV2'
  sku: { name: privateData ? 'Standard_ZRS' : 'Standard_LRS' }
  tags: tags
  properties: {
    isHnsEnabled: true
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowSharedKeyAccess: false
    allowBlobPublicAccess: false
    publicNetworkAccess: privateData ? 'Disabled' : 'Enabled'
  }
}

resource lakeBlobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' existing = {
  parent: lake
  name: 'default'
}

resource managed 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: lakeBlobs
  name: 'managed'
  properties: { publicAccess: 'None' }
}

var blobContributor = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')
resource lakeAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: lake
  name: guid(lake.id, accessConnector.id, blobContributor)
  properties: {
    principalId: accessConnector.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: blobContributor
  }
}

module dfsDns 'private-dns.bicep' = if (privateData) {
  name: '${name}-dfs-dns'
  params: { zoneName: 'privatelink.dfs.${environment().suffixes.storage}', networkId: networkId }
}

module lakeEndpoints 'private-endpoint.bicep' = [for group in ['blob', 'dfs']: if (privateData) {
  name: '${name}-lake-${group}'
  params: {
    name: '${name}-lake-${group}'
    location: location
    resourceId: lake.id
    groupId: group
    subnetId: endpointSubnetId
    dnsZoneId: group == 'blob' ? blobDnsZoneId : dfsDns!.outputs.id
    tags: tags
  }
}]

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: '${name}-kv'
  location: location
  tags: tags
  properties: {
    tenantId: tenant().tenantId
    sku: { family: 'A', name: 'standard' }
    accessPolicies: []
    enableRbacAuthorization: true
    enablePurgeProtection: true
    softDeleteRetentionInDays: 90
    publicNetworkAccess: privateData ? 'Disabled' : 'Enabled'
  }
}

var secretsOfficer = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b86a8fe4-44ce-4948-aee5-eccb2c155cd7')
resource vaultOperator 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(vaultOperatorObjectId)) {
  scope: vault
  name: guid(vault.id, vaultOperatorObjectId, secretsOfficer)
  properties: { principalId: vaultOperatorObjectId, roleDefinitionId: secretsOfficer }
}

module vaultDns 'private-dns.bicep' = if (privateData) {
  name: '${name}-vault-dns'
  params: { zoneName: 'privatelink.vaultcore.azure.net', networkId: networkId }
}

module vaultEndpoint 'private-endpoint.bicep' = if (privateData) {
  name: '${name}-vault-endpoint'
  params: {
    name: '${name}-vault'
    location: location
    resourceId: vault.id
    groupId: 'vault'
    subnetId: endpointSubnetId
    dnsZoneId: vaultDns!.outputs.id
    tags: tags
  }
}

module postgresDns 'private-dns.bicep' = {
  name: '${name}-postgres-dns'
  params: { zoneName: '${name}.postgres.database.azure.com', networkId: networkId }
}

resource postgres 'Microsoft.DBforPostgreSQL/flexibleServers@2024-08-01' = {
  name: '${name}-pg'
  location: location
  tags: tags
  sku: {
    name: privateData ? 'Standard_D2ds_v5' : 'Standard_B1ms'
    tier: privateData ? 'GeneralPurpose' : 'Burstable'
  }
  properties: {
    createMode: 'Create'
    version: '16'
    administratorLogin: postgresAdmin
    administratorLoginPassword: postgresPassword
    storage: { storageSizeGB: 32, autoGrow: 'Enabled' }
    backup: { backupRetentionDays: privateData ? 14 : 7, geoRedundantBackup: 'Disabled' }
    network: {
      delegatedSubnetResourceId: postgresSubnetId
      privateDnsZoneArmResourceId: postgresDns.outputs.id
      publicNetworkAccess: 'Disabled'
    }
  }
}

resource operational 'Microsoft.DBforPostgreSQL/flexibleServers/databases@2024-08-01' = {
  parent: postgres
  name: 'tiip'
  properties: { charset: 'UTF8', collation: 'en_US.utf8' }
}

output workspaceUrl string = 'https://${workspace.properties.workspaceUrl}'
output accessConnectorId string = accessConnector.id
output accessConnectorPrincipalId string = accessConnector.identity.principalId
output lakeName string = lake.name
output postgresHost string = postgres.properties.fullyQualifiedDomainName
output postgresDatabase string = operational.name
output vaultName string = vault.name
