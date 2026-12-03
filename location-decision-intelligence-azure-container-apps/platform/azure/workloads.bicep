targetScope = 'resourceGroup'

param location string = resourceGroup().location
param environmentName string
param registryName string
param pullIdentityName string

@description('Image reference relative to its ACR hostname, preferably a digest.')
@minLength(1)
param webImage string

@description('Image reference relative to its ACR hostname, preferably a digest.')
@minLength(1)
param apiImage string

@secure()
@minLength(32)
param bffKey string

@secure()
@minLength(1)
param databaseConnectionString string

resource containerEnvironment 'Microsoft.App/managedEnvironments@2025-07-01' existing = {
  name: environmentName
}

resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = {
  name: registryName
}

resource pullIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' existing = {
  name: pullIdentityName
}

var pullIdentityConfiguration = {
  type: 'UserAssigned'
  userAssignedIdentities: { '${pullIdentity.id}': {} }
}
var registryConfiguration = {
  server: registry.properties.loginServer
  identity: pullIdentity.id
}

resource api 'Microsoft.App/containerApps@2025-07-01' = {
  name: 'ldi-api'
  location: location
  identity: pullIdentityConfiguration
  properties: {
    managedEnvironmentId: containerEnvironment.id
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: { external: false, targetPort: 8080, allowInsecure: false }
      registries: [registryConfiguration]
      identitySettings: [{ identity: pullIdentity.id, lifecycle: 'None' }]
      secrets: [
        { name: 'bff-key', value: bffKey }
        { name: 'postgres-connection', value: databaseConnectionString }
      ]
    }
    template: {
      containers: [
        {
          name: 'api'
          image: '${registry.properties.loginServer}/${apiImage}'
          env: [
            { name: 'LDI_BFF_KEY', secretRef: 'bff-key' }
            { name: 'ConnectionStrings__Portfolio', secretRef: 'postgres-connection' }
          ]
          probes: [
            { type: 'Liveness', httpGet: { path: '/healthz', port: 8080 } }
            { type: 'Readiness', httpGet: { path: '/readyz', port: 8080 } }
          ]
          resources: { cpu: json('0.5'), memory: '1Gi' }
        }
      ]
      scale: { minReplicas: 1, maxReplicas: 3 }
    }
  }
}

var products = ['micasa', 'minegocio', 'miinversion']
resource sites 'Microsoft.App/containerApps@2025-07-01' = [
  for product in products: {
    name: product
    location: location
    identity: pullIdentityConfiguration
    properties: {
      managedEnvironmentId: containerEnvironment.id
      configuration: {
        activeRevisionsMode: 'Single'
        ingress: { external: true, targetPort: 3000, allowInsecure: false }
        registries: [registryConfiguration]
        identitySettings: [{ identity: pullIdentity.id, lifecycle: 'None' }]
        secrets: [{ name: 'bff-key', value: bffKey }]
      }
      template: {
        containers: [
          {
            name: 'web'
            image: '${registry.properties.loginServer}/${webImage}'
            env: [
              { name: 'LDI_PRODUCT', value: product }
              { name: 'LDI_API_URL', value: 'https://${api.properties.configuration.ingress.fqdn}' }
              { name: 'LDI_BFF_KEY', secretRef: 'bff-key' }
            ]
            resources: { cpu: json('0.5'), memory: '1Gi' }
          }
        ]
        scale: { minReplicas: 1, maxReplicas: 3 }
      }
    }
  }
]

output siteUrls array = [for (product, i) in products: {
  product: product
  url: 'https://${sites[i].properties.configuration.ingress.fqdn}'
}]
