param name string
param location string
param tags object
param privateData bool
param networkId string
param functionSubnetId string
param endpointSubnetId string
param blobDnsZoneId string
param serviceBusName string
param queueName string
param eventHubsName string
param streamBackend string
param kafkaBootstrapServers string
param kafkaInputTopic string
param vaultName string
param provisionNotificationApp bool
param insightsConnectionString string

var apps = provisionNotificationApp ? ['ingest', 'relay', 'notify'] : ['ingest', 'relay']

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: '${replace(name, '-', '')}func'
  location: location
  kind: 'StorageV2'
  sku: { name: privateData ? 'Standard_ZRS' : 'Standard_LRS' }
  tags: tags
  properties: {
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowSharedKeyAccess: false
    allowBlobPublicAccess: false
    publicNetworkAccess: privateData ? 'Disabled' : 'Enabled'
  }
}

resource blobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' existing = {
  parent: storage
  name: 'default'
}

resource packages 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = [for app in apps: {
  parent: blobs
  name: 'deploy-${app}'
  properties: { publicAccess: 'None' }
}]

resource identities 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = [for app in apps: {
  name: '${name}-${app}-id'
  location: location
  tags: tags
}]

var blobOwner = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b7e6dc6d-f1e8-4753-8033-0f276bb0955b')
resource hostAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for (app, i) in apps: {
  scope: storage
  name: guid(storage.id, app, identities[i].id, blobOwner)
  properties: {
    principalId: identities[i].properties.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: blobOwner
  }
}]

resource bus 'Microsoft.ServiceBus/namespaces@2024-01-01' existing = { name: serviceBusName }
resource queue 'Microsoft.ServiceBus/namespaces/queues@2024-01-01' existing = { parent: bus, name: queueName }

var busSender = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '69a216fc-b8fb-44d8-bc22-1f3c2cd27a39')
var busReceiver = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4f6d3b9b-027b-4f4c-9142-0e5a2a2247e0')
resource publisher 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: queue
  name: guid(queue.id, identities[0].id, busSender)
  properties: { principalId: identities[0].properties.principalId, principalType: 'ServicePrincipal', roleDefinitionId: busSender }
}

resource receiver 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: queue
  name: guid(queue.id, identities[1].id, busReceiver)
  properties: { principalId: identities[1].properties.principalId, principalType: 'ServicePrincipal', roleDefinitionId: busReceiver }
}

resource eventHubs 'Microsoft.EventHub/namespaces@2024-01-01' existing = if (streamBackend == 'eventHubs') { name: eventHubsName }
resource rawStream 'Microsoft.EventHub/namespaces/eventhubs@2024-01-01' existing = if (streamBackend == 'eventHubs') { parent: eventHubs, name: kafkaInputTopic }

var eventSender = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '2b629674-e913-4c01-ae53-ef4638d8f975')
resource relaySendsEvents 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (streamBackend == 'eventHubs') {
  scope: rawStream
  name: guid(rawStream.id, identities[1].id, eventSender)
  properties: { principalId: identities[1].properties.principalId, principalType: 'ServicePrincipal', roleDefinitionId: eventSender }
}

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' existing = { name: vaultName }
var kafkaSecrets = ['kafka-ca-pem', 'kafka-client-cert', 'kafka-client-key']

var kafkaSettings = [for secret in kafkaSecrets: {
  name: toUpper(replace(secret, '-', '_'))
  value: '@Microsoft.KeyVault(VaultName=${vaultName};SecretName=${secret})'
}]

var vaultSecretsUser = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4633458b-17de-408a-b874-0445c86b69e6')
resource relayCertificateAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (streamBackend == 'existingKafka') {
  scope: vault
  name: guid(vault.id, identities[1].id, vaultSecretsUser)
  properties: { principalId: identities[1].properties.principalId, principalType: 'ServicePrincipal', roleDefinitionId: vaultSecretsUser }
}

module hostEndpoint 'private-endpoint.bicep' = if (privateData) {
  name: '${name}-host-blob-endpoint'
  params: {
    name: '${name}-host-blob'
    location: location
    resourceId: storage.id
    groupId: 'blob'
    subnetId: endpointSubnetId
    dnsZoneId: blobDnsZoneId
    tags: tags
  }
}

resource plans 'Microsoft.Web/serverfarms@2024-11-01' = [for app in apps: {
  name: '${name}-${app}-fc'
  location: location
  kind: 'linux'
  sku: { name: 'FC1', tier: 'FlexConsumption' }
  properties: { reserved: true }
  tags: tags
}]

resource functionApps 'Microsoft.Web/sites@2024-11-01' = [for (app, i) in apps: {
  name: '${name}-${app}'
  location: location
  kind: 'functionapp,linux'
  tags: tags
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: { '${identities[i].id}': {} }
  }
  properties: {
    serverFarmId: plans[i].id
    httpsOnly: true
    publicNetworkAccess: app == 'ingest' ? 'Enabled' : 'Disabled'
    virtualNetworkSubnetId: functionSubnetId
    keyVaultReferenceIdentity: identities[i].id
    functionAppConfig: {
      deployment: {
        storage: {
          type: 'blobContainer'
          value: '${storage.properties.primaryEndpoints.blob}${packages[i].name}'
          authentication: { type: 'UserAssignedIdentity', userAssignedIdentityResourceId: identities[i].id }
        }
      }
      runtime: { name: 'dotnet-isolated', version: '10.0' }
      scaleAndConcurrency: { instanceMemoryMB: 2048, maximumInstanceCount: 40 }
    }
    siteConfig: {
      minTlsVersion: '1.2'
      ftpsState: 'Disabled'
      appSettings: concat([
        { name: 'APPLICATIONINSIGHTS_CONNECTION_STRING', value: insightsConnectionString }
        { name: 'AzureWebJobsStorage__accountName', value: storage.name }
        { name: 'AzureWebJobsStorage__clientId', value: identities[i].properties.clientId }
        { name: 'AzureWebJobsStorage__credential', value: 'managedidentity' }
        { name: 'AZURE_CLIENT_ID', value: identities[i].properties.clientId }
      ], app == 'notify' ? [] : [
        { name: 'TelemetryBus__clientId', value: identities[i].properties.clientId }
        { name: 'TelemetryBus__credential', value: 'managedidentity' }
        { name: 'TelemetryBus__fullyQualifiedNamespace', value: '${serviceBusName}.servicebus.windows.net' }
        { name: 'TELEMETRY_QUEUE', value: queueName }
      ], app == 'relay' ? [
        { name: 'STREAM_BACKEND', value: streamBackend }
        { name: 'KAFKA_BOOTSTRAP_SERVERS', value: kafkaBootstrapServers }
        { name: 'KAFKA_INPUT_TOPIC', value: kafkaInputTopic }
      ] : [], app == 'relay' && streamBackend == 'existingKafka' ? kafkaSettings : [])
    }
  }
  dependsOn: [hostAccess, hostEndpoint, publisher, receiver, relaySendsEvents, relayCertificateAccess]
}]

resource disableFtpBasic 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2024-11-01' = [for (_, i) in apps: {
  name: 'ftp'
  parent: functionApps[i]
  properties: { allow: false }
}]

resource disableScmBasic 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2024-11-01' = [for (_, i) in apps: {
  name: 'scm'
  parent: functionApps[i]
  properties: { allow: false }
}]

module appDns 'private-dns.bicep' = {
  name: '${name}-app-dns'
  params: { zoneName: 'privatelink.azurewebsites.net', networkId: networkId }
}

module privateApps 'private-endpoint.bicep' = [for (app, i) in apps: if (app != 'ingest') {
  name: '${name}-${app}-endpoint'
  params: {
    name: '${name}-${app}'
    location: location
    resourceId: functionApps[i].id
    groupId: 'sites'
    subnetId: endpointSubnetId
    dnsZoneId: appDns.outputs.id
    tags: tags
  }
}]

output ingestApp string = functionApps[0].name
output relayApp string = functionApps[1].name
output notificationApp string = provisionNotificationApp ? functionApps[2].name : ''
output notificationEndpoint string = provisionNotificationApp ? 'https://${functionApps[2].properties.defaultHostName}/api/v2/SendAlert' : ''
