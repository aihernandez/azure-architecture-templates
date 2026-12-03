param suffix string
param location string
param tags object
param appsSubnetId string
param workspaceId string
param insightsConnectionString string
param registryHost string
param pullIdentityId string
param apiImage string
param webImage string
param apiMinReplicas int
param apiMaxReplicas int
param enablePublicTraffic bool
param publicOrigin string
param knownProxyNetworks string[]
param databaseConnectionString string
param blobUri string
param keyUri string
param emailEndpoint string
param emailSender string

resource environment 'Microsoft.App/managedEnvironments@2025-07-01' = {
  name: 'cae-${suffix}'
  location: location
  tags: tags
  properties: {
    vnetConfiguration: { infrastructureSubnetId: appsSubnetId, internal: true }
    publicNetworkAccess: 'Disabled'
    workloadProfiles: [{ name: 'Consumption', workloadProfileType: 'Consumption' }]
    appLogsConfiguration: { destination: 'azure-monitor' }
  }
}

resource environmentDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'logs'
  scope: environment
  properties: {
    workspaceId: workspaceId
    logAnalyticsDestinationType: 'Dedicated'
    logs: [
      { category: 'ContainerAppConsoleLogs', enabled: true }
      { category: 'ContainerAppSystemLogs', enabled: true }
    ]
  }
}

var registry = { server: registryHost, identity: pullIdentityId }
var ingress = { external: true, targetPort: 8080, transport: 'http', allowInsecure: false }
var apiSettings = [
  { name: 'ASPNETCORE_ENVIRONMENT', value: 'Production' }
  { name: 'ASPNETCORE_HTTP_PORTS', value: '8080' }
  { name: 'Deployment__PublicOrigin', value: publicOrigin }
  { name: 'ConnectionStrings__Database', value: databaseConnectionString }
  { name: 'Azure__Enabled', value: 'true' }
  { name: 'Azure__Email__Endpoint', value: emailEndpoint }
  { name: 'Azure__Email__Sender', value: emailSender }
  { name: 'Email__Provider', value: 'Azure' }
  { name: 'Email__OutboxEnabled', value: 'true' }
  { name: 'DataProtection__ApplicationName', value: 'identity-react-${suffix}' }
  { name: 'DataProtection__BlobUri', value: blobUri }
  { name: 'DataProtection__KeyVaultKeyUri', value: keyUri }
  { name: 'APPLICATIONINSIGHTS_CONNECTION_STRING', value: insightsConnectionString }
]
var proxyNetworks = [
  for (network, i) in knownProxyNetworks: { name: 'Deployment__KnownNetworks__${i}', value: network }
]

resource api 'Microsoft.App/containerApps@2025-07-01' = {
  name: 'ca-api-${suffix}'
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned, UserAssigned'
    userAssignedIdentities: { '${pullIdentityId}': {} }
  }
  properties: {
    managedEnvironmentId: environment.id
    configuration: {
      activeRevisionsMode: 'Single'
      registries: [registry]
      ingress: ingress
      identitySettings: [{ identity: pullIdentityId, lifecycle: 'None' }]
    }
    template: {
      containers: [
        {
          name: 'api'
          image: '${registryHost}/${apiImage}'
          env: concat(apiSettings, proxyNetworks)
          resources: { cpu: json('0.5'), memory: '1Gi' }
          probes: [
            { type: 'Liveness', httpGet: { path: '/alive', port: 8080 }, initialDelaySeconds: 15, periodSeconds: 30 }
            {
              type: 'Readiness'
              httpGet: { path: enablePublicTraffic ? '/ready' : '/alive', port: 8080 }
              initialDelaySeconds: 10
              periodSeconds: 15
              timeoutSeconds: 10
            }
          ]
        }
      ]
      scale: { minReplicas: apiMinReplicas, maxReplicas: apiMaxReplicas }
    }
  }
}

resource web 'Microsoft.App/containerApps@2025-07-01' = {
  name: 'ca-web-${suffix}'
  location: location
  tags: tags
  identity: { type: 'UserAssigned', userAssignedIdentities: { '${pullIdentityId}': {} } }
  properties: {
    managedEnvironmentId: environment.id
    configuration: {
      activeRevisionsMode: 'Single'
      registries: [registry]
      ingress: ingress
      identitySettings: [{ identity: pullIdentityId, lifecycle: 'None' }]
    }
    template: {
      containers: [
        {
          name: 'web'
          image: '${registryHost}/${webImage}'
          resources: { cpu: json('0.25'), memory: '0.5Gi' }
          probes: [{ type: 'Liveness', httpGet: { path: '/alive', port: 8080 }, periodSeconds: 30 }]
        }
      ]
      scale: { minReplicas: 1, maxReplicas: 3 }
    }
  }
}

output environmentId string = environment.id
output environmentPrivateIp string = environment.properties.staticIp
output apiPrincipalId string = api.identity.principalId
output apiHost string = api.properties.configuration.ingress.fqdn
output webHost string = web.properties.configuration.ingress.fqdn
