targetScope = 'resourceGroup'

@minLength(3)
@maxLength(10)
@description('Lowercase letters and digits. Use a different prefix or resource group per environment.')
param prefix string = 'tip'
param location string = resourceGroup().location
@allowed(['dev', 'prod'])
param environment string
@allowed(['basic', 'recommended'])
param profile string
@description('Use an IPv4 CIDR of /23 or larger, without overlaps with the Kafka network or deployment runner.')
param addressPrefix string = '10.74.0.0/22'
@allowed(['existingKafka', 'eventHubs'])
param streamBackend string = 'existingKafka'
@description('Required with existingKafka. Kafka bootstrap host:port list. Configure reachability and client certificates before publishing the bridge package.')
param kafkaBootstrapServers string = ''
param kafkaInputTopic string = 'telemetry-raw'
param kafkaOutputTopic string = 'telemetry-processed'
@description('External notification endpoint compatible with TIIP TNH. Provision an adapter host only when implementing an independent endpoint.')
param notificationUrl string = ''
param provisionNotificationApp bool = false
@minLength(1)
param operationsEmail string
param postgresAdmin string = 'tipadmin'
@secure()
param postgresPassword string
@description('Entra principal object ID for the operator allowed to rotate application secrets. Empty skips this role assignment.')
param vaultOperatorObjectId string = ''

var name = '${prefix}-${environment}-${take(uniqueString(resourceGroup().id, prefix, environment), 5)}'
var privateData = profile == 'recommended'
var useEventHubs = streamBackend == 'eventHubs'
var tags = { workload: 'tip-databricks', environment: environment, profile: profile }

module network 'modules/network.bicep' = {
  name: '${name}-network'
  params: { name: name, location: location, addressPrefix: addressPrefix, tags: tags }
}

module data 'modules/data.bicep' = {
  name: '${name}-data'
  params: {
    name: name
    location: location
    tags: tags
    privateData: privateData
    postgresAdmin: postgresAdmin
    postgresPassword: postgresPassword
    vaultOperatorObjectId: vaultOperatorObjectId
    networkId: network.outputs.networkId
    postgresSubnetId: network.outputs.postgresSubnetId
    endpointSubnetId: network.outputs.endpointSubnetId
    blobDnsZoneId: network.outputs.blobDnsZoneId
    databricksHostSubnet: network.outputs.databricksHostSubnet
    databricksContainerSubnet: network.outputs.databricksContainerSubnet
  }
}

module messaging 'modules/messaging.bicep' = {
  name: '${name}-messaging'
  params: {
    name: name
    location: location
    tags: tags
    privateData: privateData
    useEventHubs: useEventHubs
    networkId: network.outputs.networkId
    endpointSubnetId: network.outputs.endpointSubnetId
    databricksPrincipalId: data.outputs.accessConnectorPrincipalId
  }
}

module monitoring 'modules/monitoring.bicep' = {
  name: '${name}-monitoring'
  params: {
    name: name
    location: location
    tags: tags
    operationsEmail: operationsEmail
    serviceBusId: messaging.outputs.serviceBusId
    queueName: messaging.outputs.queueName
  }
}

module functions 'modules/functions.bicep' = {
  name: '${name}-functions'
  params: {
    name: name
    location: location
    tags: tags
    privateData: privateData
    networkId: network.outputs.networkId
    functionSubnetId: network.outputs.functionSubnetId
    endpointSubnetId: network.outputs.endpointSubnetId
    blobDnsZoneId: network.outputs.blobDnsZoneId
    serviceBusName: messaging.outputs.serviceBusName
    queueName: messaging.outputs.queueName
    eventHubsName: messaging.outputs.eventHubsName
    streamBackend: streamBackend
    kafkaBootstrapServers: useEventHubs ? messaging.outputs.kafkaBootstrapServers : kafkaBootstrapServers
    kafkaInputTopic: useEventHubs ? messaging.outputs.inputTopic : kafkaInputTopic
    vaultName: data.outputs.vaultName
    provisionNotificationApp: provisionNotificationApp
    insightsConnectionString: monitoring.outputs.insightsConnectionString
  }
}

output databricksHost string = data.outputs.workspaceUrl
output accessConnectorId string = data.outputs.accessConnectorId
output lakeStorageAccount string = data.outputs.lakeName
output postgresHost string = data.outputs.postgresHost
output postgresDatabase string = data.outputs.postgresDatabase
output keyVaultName string = data.outputs.vaultName
output serviceBusNamespace string = messaging.outputs.serviceBusName
output telemetryQueue string = messaging.outputs.queueName
output streamInputTopic string = useEventHubs ? messaging.outputs.inputTopic : kafkaInputTopic
output streamOutputTopic string = useEventHubs ? messaging.outputs.outputTopic : kafkaOutputTopic
output ingestFunctionApp string = functions.outputs.ingestApp
output relayFunctionApp string = functions.outputs.relayApp
output notificationFunctionApp string = functions.outputs.notificationApp
output notificationEndpoint string = provisionNotificationApp ? functions.outputs.notificationEndpoint : notificationUrl
