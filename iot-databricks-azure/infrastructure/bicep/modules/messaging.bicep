param name string
param location string
param tags object
param privateData bool
param useEventHubs bool
param networkId string
param endpointSubnetId string
param databricksPrincipalId string

resource bus 'Microsoft.ServiceBus/namespaces@2024-01-01' = {
  name: '${name}-bus'
  location: location
  tags: tags
  sku: privateData ? { name: 'Premium', tier: 'Premium', capacity: 1 } : { name: 'Standard', tier: 'Standard' }
  properties: union({
    disableLocalAuth: true
    minimumTlsVersion: '1.2'
    publicNetworkAccess: privateData ? 'Disabled' : 'Enabled'
  }, privateData ? { premiumMessagingPartitions: 1 } : {})
}

resource queue 'Microsoft.ServiceBus/namespaces/queues@2024-01-01' = {
  parent: bus
  name: 'telemetry-ingress'
  properties: {
    requiresDuplicateDetection: true
    duplicateDetectionHistoryTimeWindow: 'PT10M'
    defaultMessageTimeToLive: 'P7D'
    lockDuration: 'PT1M'
    maxDeliveryCount: 10
    deadLetteringOnMessageExpiration: true
  }
}

var topics = ['telemetry-raw', 'telemetry-processed']
resource eventHubs 'Microsoft.EventHub/namespaces@2024-01-01' = if (useEventHubs) {
  name: '${name}-events'
  location: location
  tags: tags
  sku: { name: 'Standard', tier: 'Standard', capacity: 1 }
  properties: {
    disableLocalAuth: true
    minimumTlsVersion: '1.2'
    publicNetworkAccess: privateData ? 'Disabled' : 'Enabled'
  }
}

resource hubs 'Microsoft.EventHub/namespaces/eventhubs@2024-01-01' = [for topic in topics: if (useEventHubs) {
  parent: eventHubs
  name: topic
  properties: { partitionCount: 4, messageRetentionInDays: 7 }
}]

var eventReceiver = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'a638d3c7-ab3a-418d-83e6-5f17a39d4fde')
var eventSender = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '2b629674-e913-4c01-ae53-ef4638d8f975')

resource streamReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useEventHubs) {
  scope: hubs[0]
  name: guid(eventHubs!.id, topics[0], databricksPrincipalId, eventReceiver)
  properties: { principalId: databricksPrincipalId, principalType: 'ServicePrincipal', roleDefinitionId: eventReceiver }
}

resource streamWriter 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useEventHubs) {
  scope: hubs[1]
  name: guid(eventHubs!.id, topics[1], databricksPrincipalId, eventSender)
  properties: { principalId: databricksPrincipalId, principalType: 'ServicePrincipal', roleDefinitionId: eventSender }
}

module messagingDns 'private-dns.bicep' = if (privateData) {
  name: '${name}-messaging-dns'
  params: { zoneName: 'privatelink.servicebus.windows.net', networkId: networkId }
}

module busEndpoint 'private-endpoint.bicep' = if (privateData) {
  name: '${name}-bus-endpoint'
  params: {
    name: '${name}-bus'
    location: location
    resourceId: bus.id
    groupId: 'namespace'
    subnetId: endpointSubnetId
    dnsZoneId: messagingDns!.outputs.id
    tags: tags
  }
}

module streamEndpoint 'private-endpoint.bicep' = if (privateData && useEventHubs) {
  name: '${name}-events-endpoint'
  params: {
    name: '${name}-events'
    location: location
    resourceId: eventHubs!.id
    groupId: 'namespace'
    subnetId: endpointSubnetId
    dnsZoneId: messagingDns!.outputs.id
    tags: tags
  }
}

output serviceBusId string = bus.id
output serviceBusName string = bus.name
output queueName string = queue.name
output eventHubsName string = useEventHubs ? eventHubs!.name : ''
output kafkaBootstrapServers string = useEventHubs ? '${eventHubs!.name}.servicebus.windows.net:9093' : ''
output inputTopic string = useEventHubs ? topics[0] : ''
output outputTopic string = useEventHubs ? topics[1] : ''
