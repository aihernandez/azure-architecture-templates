targetScope = 'resourceGroup'

@description('Lowercase alphanumeric prefix shared by the environment resources.')
@minLength(3)
@maxLength(15)
param namePrefix string
param location string = resourceGroup().location
param entraApiClientId string
param postgresAdminGroupName string
param postgresAdminGroupObjectId string

type modelDeployment = {
  model: string
  version: string
  sku: string
  @minValue(1)
  capacity: int
}

param chat modelDeployment
param embeddings modelDeployment
@minValue(1)
param embeddingDimensions int = 1536

var name = '${namePrefix}-${take(uniqueString(resourceGroup().id, namePrefix), 6)}'
var postgresDatabase = 'enterprisechat'
var documentContainer = 'documents'
var subnetNames = {
  app: 'app-integration'
  database: 'postgres'
  endpoints: 'private-endpoints'
}

resource network 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: '${name}-vnet'
  location: location
  properties: {
    addressSpace: { addressPrefixes: ['10.46.0.0/24'] }
    subnets: [
      {
        name: subnetNames.app
        properties: {
          addressPrefix: '10.46.0.0/26'
          delegations: [{ name: 'web', properties: { serviceName: 'Microsoft.Web/serverFarms' } }]
        }
      }
      {
        name: subnetNames.database
        properties: {
          addressPrefix: '10.46.0.64/27'
          delegations: [{ name: 'postgres', properties: { serviceName: 'Microsoft.DBforPostgreSQL/flexibleServers' } }]
        }
      }
      {
        name: subnetNames.endpoints
        properties: {
          addressPrefix: '10.46.0.96/27'
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
    ]
  }
}

resource postgresDns 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: '${name}.postgres.database.azure.com'
  location: 'global'
}

resource postgresDnsLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: postgresDns
  name: 'workload'
  location: 'global'
  properties: {
    registrationEnabled: false
    virtualNetwork: { id: network.id }
  }
}

resource postgres 'Microsoft.DBforPostgreSQL/flexibleServers@2024-08-01' = {
  name: '${name}-pg'
  location: location
  sku: { name: 'Standard_B2s', tier: 'Burstable' }
  properties: {
    version: '16'
    authConfig: {
      activeDirectoryAuth: 'Enabled'
      passwordAuth: 'Disabled'
      tenantId: subscription().tenantId
    }
    network: {
      delegatedSubnetResourceId: '${network.id}/subnets/${subnetNames.database}'
      privateDnsZoneArmResourceId: postgresDns.id
    }
    storage: { storageSizeGB: 32 }
    backup: { backupRetentionDays: 7 }
  }
  dependsOn: [postgresDnsLink]
}

resource pgAdmin 'Microsoft.DBforPostgreSQL/flexibleServers/administrators@2024-08-01' = {
  parent: postgres
  name: postgresAdminGroupObjectId
  properties: {
    principalName: postgresAdminGroupName
    principalType: 'Group'
    tenantId: subscription().tenantId
  }
}

resource database 'Microsoft.DBforPostgreSQL/flexibleServers/databases@2024-08-01' = {
  parent: postgres
  name: postgresDatabase
  properties: { charset: 'UTF8', collation: 'en_US.utf8' }
}

resource pgExtensions 'Microsoft.DBforPostgreSQL/flexibleServers/configurations@2024-08-01' = {
  parent: postgres
  name: 'azure.extensions'
  properties: { source: 'user-override', value: 'VECTOR' }
}

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: '${namePrefix}${take(uniqueString(resourceGroup().id, namePrefix), 6)}pdf'
  location: location
  kind: 'StorageV2'
  sku: { name: 'Standard_LRS' }
  properties: {
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    minimumTlsVersion: 'TLS1_2'
    publicNetworkAccess: 'Disabled'
    supportsHttpsTrafficOnly: true
  }
}

resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storage
  name: 'default'
}

resource documents 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: blobService
  name: documentContainer
  properties: { publicAccess: 'None' }
}

resource ai 'Microsoft.CognitiveServices/accounts@2024-10-01' = {
  name: '${name}-ai'
  location: location
  kind: 'OpenAI'
  sku: { name: 'S0' }
  properties: {
    customSubDomainName: '${name}-ai'
    disableLocalAuth: true
    publicNetworkAccess: 'Disabled'
  }
}

resource chatModel 'Microsoft.CognitiveServices/accounts/deployments@2024-10-01' = {
  parent: ai
  name: 'chat'
  sku: { name: chat.sku, capacity: chat.capacity }
  properties: {
    model: { format: 'OpenAI', name: chat.model, version: chat.version }
    versionUpgradeOption: 'NoAutoUpgrade'
  }
}

resource embeddingModel 'Microsoft.CognitiveServices/accounts/deployments@2024-10-01' = {
  parent: ai
  name: 'embeddings'
  sku: { name: embeddings.sku, capacity: embeddings.capacity }
  properties: {
    model: { format: 'OpenAI', name: embeddings.model, version: embeddings.version }
    versionUpgradeOption: 'NoAutoUpgrade'
  }
  // Serialize mutations of the same Azure OpenAI account.
  dependsOn: [chatModel]
}

module blobLink 'modules/private-endpoint.bicep' = {
  name: '${name}-blob-link'
  params: {
    endpointName: '${name}-blob-pe'
    location: location
    vnetId: network.id
    subnetName: subnetNames.endpoints
    targetId: storage.id
    groupId: 'blob'
    zoneName: 'privatelink.blob.${environment().suffixes.storage}'
  }
}

module modelLink 'modules/private-endpoint.bicep' = {
  name: '${name}-ai-link'
  params: {
    endpointName: '${name}-ai-pe'
    location: location
    vnetId: network.id
    subnetName: subnetNames.endpoints
    targetId: ai.id
    groupId: 'account'
    zoneName: 'privatelink.openai.azure.com'
  }
}

resource logs 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: '${name}-logs'
  location: location
  properties: { sku: { name: 'PerGB2018' }, retentionInDays: 30 }
}

resource insights 'Microsoft.Insights/components@2020-02-02' = {
  name: '${name}-insights'
  location: location
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logs.id
    DisableLocalAuth: true
  }
}

resource plan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: '${name}-plan'
  location: location
  kind: 'linux'
  sku: { name: 'B1', tier: 'Basic', capacity: 1 }
  properties: { reserved: true }
}

resource app 'Microsoft.Web/sites@2023-12-01' = {
  name: '${name}-web'
  location: location
  kind: 'app,linux'
  identity: { type: 'SystemAssigned' }
  properties: {
    serverFarmId: plan.id
    httpsOnly: true
    virtualNetworkSubnetId: '${network.id}/subnets/${subnetNames.app}'
    siteConfig: {
      linuxFxVersion: 'DOTNETCORE|10.0'
      alwaysOn: true
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      scmMinTlsVersion: '1.2'
    }
  }
}

resource appSettings 'Microsoft.Web/sites/config@2023-12-01' = {
  parent: app
  name: 'appsettings'
  properties: {
    AzureAd__TenantId: subscription().tenantId
    AzureAd__ClientId: entraApiClientId
    Postgres__Host: postgres.properties.fullyQualifiedDomainName
    Postgres__Database: database.name
    Postgres__Username: app.name
    Blob__ServiceUri: storage.properties.primaryEndpoints.blob
    Blob__Container: documents.name
    AzureOpenAI__Endpoint: ai.properties.endpoint
    AzureOpenAI__ChatDeployment: chatModel.name
    AzureOpenAI__EmbeddingDeployment: embeddingModel.name
    AzureOpenAI__EmbeddingDimensions: string(embeddingDimensions)
    APPLICATIONINSIGHTS_CONNECTION_STRING: insights.properties.ConnectionString
    APPLICATIONINSIGHTS_AUTHENTICATION_STRING: 'Authorization=AAD'
  }
}

resource ftpPolicy 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2023-12-01' = {
  parent: app
  name: 'ftp'
  properties: { allow: false }
}

resource scmPolicy 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2023-12-01' = {
  parent: app
  name: 'scm'
  properties: { allow: false }
}

resource blobAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(documents.id, app.id, 'BlobDataContributor')
  scope: documents
  properties: {
    principalId: app.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')
  }
}

resource inferenceAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(ai.id, app.id, 'OpenAIUser')
  scope: ai
  properties: {
    principalId: app.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd')
  }
}

resource telemetryAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(insights.id, app.id, 'MonitoringMetricsPublisher')
  scope: insights
  properties: {
    principalId: app.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '3913510d-42f4-4e42-8a64-420c390055eb')
  }
}

output appName string = app.name
output appUrl string = 'https://${app.properties.defaultHostName}'
output appPrincipalId string = app.identity.principalId
output postgresHost string = postgres.properties.fullyQualifiedDomainName
output postgresDatabaseName string = database.name
