targetScope = 'resourceGroup'

@description('Lowercase letters and digits. Keep the same prefix on subsequent deployments.')
@minLength(3)
@maxLength(9)
param namePrefix string

param location string = resourceGroup().location
param tags object = {}
param vnetPrefix string = '10.42.0.0/16'
param appsSubnetPrefix string = '10.42.0.0/24'
param endpointsSubnetPrefix string = '10.42.1.0/24'

@description('Existing Microsoft Entra group for SQL administration and schema migrations.')
@minLength(36)
@maxLength(36)
param sqlAdminObjectId string
@minLength(1)
param sqlAdminName string
@description('A compatible Azure SQL database SKU and tier.')
param sqlSku object = { name: 'S0', tier: 'Standard' }

@description('Azure Communication Services data geography, for example United States.')
@minLength(1)
param emailDataLocation string
@description('AzureManagedDomain or a DNS domain you control and will verify before deploying workloads.')
@minLength(1)
param emailDomainName string = 'AzureManagedDomain'
@description('Optional custom Front Door hostname. Verify ownership before enabling the routes.')
param publicHostname string = ''

@allowed(['foundation', 'workloads', 'publish'])
param phase string = 'foundation'

@sealed()
type WorkloadSettings = {
  @minLength(1)
  apiImage: string
  @minLength(1)
  webImage: string
  @minLength(36)
  @maxLength(36)
  emailRoleDefinitionGuid: string
  @minLength(3)
  emailSender: string
  @minLength(1)
  knownProxyNetworks: string[]
}

@description('Required in workloads and publish. Images are relative to the template ACR. Proxy networks must be reviewed CIDRs.')
param workload WorkloadSettings?
@minValue(1)
param apiMinReplicas int = 1
@minValue(0)
param apiAdditionalReplicas int = 2

var deployWorkloads = phase != 'foundation'
var enablePublicTraffic = phase == 'publish'
var suffix = '${namePrefix}${uniqueString(resourceGroup().id, namePrefix)}'
var registryName = 'cr${suffix}'
var edgeName = 'afd-${suffix}'
var endpointName = 'app-${suffix}'
var domainName = 'app-domain'

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: 'vnet-${suffix}'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: [vnetPrefix] }
    subnets: [
      {
        name: 'apps'
        properties: {
          addressPrefix: appsSubnetPrefix
          delegations: [{ name: 'container-apps', properties: { serviceName: 'Microsoft.App/environments' } }]
        }
      }
      {
        name: 'private-endpoints'
        properties: { addressPrefix: endpointsSubnetPrefix, privateEndpointNetworkPolicies: 'Disabled' }
      }
    ]
  }
}

resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: registryName
  location: location
  tags: tags
  sku: { name: 'Basic' }
  properties: { adminUserEnabled: false }
}

resource pullIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: 'id-pull-${suffix}'
  location: location
  tags: tags
}

resource acrPull 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(registry.id, pullIdentity.id, 'AcrPull')
  scope: registry
  properties: {
    principalId: pullIdentity.properties.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId(
      'Microsoft.Authorization/roleDefinitions',
      '7f951dda-4ed3-4680-a7ca-43fe172d538d'
    )
  }
}

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'log-${suffix}'
  location: location
  tags: tags
  properties: { sku: { name: 'PerGB2018' }, retentionInDays: 30 }
}

resource insights 'Microsoft.Insights/components@2020-02-02' = {
  name: 'appi-${suffix}'
  location: location
  kind: 'web'
  tags: tags
  properties: { Application_Type: 'web', WorkspaceResourceId: workspace.id }
}

resource edge 'Microsoft.Cdn/profiles@2024-02-01' = {
  name: edgeName
  location: 'global'
  tags: tags
  sku: { name: 'Premium_AzureFrontDoor' }
}

resource endpoint 'Microsoft.Cdn/profiles/afdEndpoints@2024-02-01' = {
  parent: edge
  name: endpointName
  location: 'global'
  properties: { enabledState: 'Enabled' }
}

resource customDomain 'Microsoft.Cdn/profiles/customDomains@2024-02-01' = if (!empty(publicHostname)) {
  parent: edge
  name: domainName
  properties: {
    hostName: publicHostname
    tlsSettings: { certificateType: 'ManagedCertificate', minimumTlsVersion: 'TLS12' }
  }
}

module data './modules/data.bicep' = {
  name: 'data-${suffix}'
  params: {
    suffix: suffix
    location: location
    tags: tags
    vnetId: vnet.id
    endpointSubnetId: '${vnet.id}/subnets/private-endpoints'
    sqlAdminObjectId: sqlAdminObjectId
    sqlAdminName: sqlAdminName
    sqlSku: sqlSku
  }
}

resource email 'Microsoft.Communication/emailServices@2023-03-31' = {
  name: 'email-${suffix}'
  location: 'global'
  tags: tags
  properties: { dataLocation: emailDataLocation }
}

resource emailDomain 'Microsoft.Communication/emailServices/domains@2023-03-31' = {
  parent: email
  name: emailDomainName
  location: 'global'
  properties: {
    domainManagement: emailDomainName == 'AzureManagedDomain' ? 'AzureManaged' : 'CustomerManaged'
    userEngagementTracking: 'Disabled'
  }
}

resource communication 'Microsoft.Communication/communicationServices@2025-09-01' = {
  name: 'acs-${suffix}'
  location: 'global'
  tags: tags
  properties: {
    dataLocation: emailDataLocation
    disableLocalAuth: true
    linkedDomains: deployWorkloads ? [emailDomain.id] : []
  }
}

resource emailDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (deployWorkloads) {
  name: 'email-delivery'
  scope: communication
  properties: {
    workspaceId: workspace.id
    logAnalyticsDestinationType: 'Dedicated'
    logs: [{ category: 'EmailStatusUpdateOperational', enabled: true }]
  }
}

module apps './modules/apps.bicep' = if (deployWorkloads) {
  name: 'apps-${suffix}'
  dependsOn: [acrPull]
  params: {
    suffix: suffix
    location: location
    tags: tags
    appsSubnetId: '${vnet.id}/subnets/apps'
    workspaceId: workspace.id
    insightsConnectionString: insights.properties.ConnectionString
    registryHost: registry.properties.loginServer
    pullIdentityId: pullIdentity.id
    apiImage: workload!.apiImage
    webImage: workload!.webImage
    apiMinReplicas: apiMinReplicas
    apiMaxReplicas: apiMinReplicas + apiAdditionalReplicas
    enablePublicTraffic: enablePublicTraffic
    publicOrigin: 'https://${empty(publicHostname) ? endpoint.properties.hostName : publicHostname}'
    knownProxyNetworks: workload!.knownProxyNetworks
    databaseConnectionString: data.outputs.databaseConnectionString
    blobUri: data.outputs.blobUri
    keyUri: data.outputs.keyUri
    emailEndpoint: 'https://${communication.properties.hostName}'
    emailSender: workload!.emailSender
  }
}

module access './modules/access.bicep' = if (deployWorkloads) {
  name: 'access-${suffix}'
  params: {
    suffix: suffix
    apiPrincipalId: apps!.outputs.apiPrincipalId
    emailRoleDefinitionGuid: workload!.emailRoleDefinitionGuid
    communicationName: communication.name
  }
}

module routes './modules/edge.bicep' = if (deployWorkloads) {
  name: 'routes-${suffix}'
  dependsOn: [access]
  params: {
    profileName: edge.name
    endpointName: endpoint.name
    customDomainId: empty(publicHostname) ? '' : customDomain!.id
    wafName: 'waf${suffix}'
    location: location
    workspaceId: workspace.id
    environmentId: apps!.outputs.environmentId
    webHost: apps!.outputs.webHost
    apiHost: apps!.outputs.apiHost
    enablePublicTraffic: enablePublicTraffic
  }
}

output registryHost string = registry.properties.loginServer
output sqlServerFqdn string = data.outputs.sqlServerFqdn
output databaseName string = data.outputs.databaseName
output publicOrigin string = 'https://${empty(publicHostname) ? endpoint.properties.hostName : publicHostname}'
output frontDoorHostname string = endpoint.properties.hostName
output emailDomainId string = emailDomain.id
output apiPrincipalId string = deployWorkloads ? apps!.outputs.apiPrincipalId : ''
output containerAppsEnvironmentId string = deployWorkloads ? apps!.outputs.environmentId : ''
output containerAppsPrivateIp string = deployWorkloads ? apps!.outputs.environmentPrivateIp : ''
output apiPrivateHostname string = deployWorkloads ? apps!.outputs.apiHost : ''
