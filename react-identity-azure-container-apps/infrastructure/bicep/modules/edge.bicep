param profileName string
param endpointName string
param customDomainId string
param wafName string
param location string
param workspaceId string
param environmentId string
param webHost string
param apiHost string
param enablePublicTraffic bool

resource profile 'Microsoft.Cdn/profiles@2024-02-01' existing = {
  name: profileName
}

resource endpoint 'Microsoft.Cdn/profiles/afdEndpoints@2024-02-01' existing = {
  parent: profile
  name: endpointName
}

resource waf 'Microsoft.Network/FrontDoorWebApplicationFirewallPolicies@2024-02-01' = {
  name: wafName
  location: 'global'
  sku: { name: 'Premium_AzureFrontDoor' }
  properties: {
    policySettings: { enabledState: 'Enabled', mode: 'Prevention', requestBodyCheck: 'Enabled' }
    managedRules: {
      managedRuleSets: [
        { ruleSetType: 'Microsoft_DefaultRuleSet', ruleSetVersion: '2.1', ruleSetAction: 'Block' }
        { ruleSetType: 'Microsoft_BotManagerRuleSet', ruleSetVersion: '1.0', ruleSetAction: 'Block' }
      ]
    }
  }
}

var destinations = [
  { name: 'web', host: webHost, probe: '/alive', paths: ['/*'] }
  { name: 'api', host: apiHost, probe: '/ready', paths: ['/api', '/api/*'] }
]

resource groups 'Microsoft.Cdn/profiles/originGroups@2024-02-01' = [
  for item in destinations: {
    parent: profile
    name: item.name
    properties: {
      healthProbeSettings: {
        probePath: item.probe
        probeRequestType: 'GET'
        probeProtocol: 'Https'
        probeIntervalInSeconds: 60
      }
      loadBalancingSettings: { sampleSize: 4, successfulSamplesRequired: 3, additionalLatencyInMilliseconds: 50 }
    }
  }
]

resource origins 'Microsoft.Cdn/profiles/originGroups/origins@2024-02-01' = [
  for (item, i) in destinations: {
    parent: groups[i]
    name: item.name
    properties: {
      hostName: item.host
      originHostHeader: item.host
      httpsPort: 443
      priority: 1
      weight: 1000
      enforceCertificateNameCheck: true
      enabledState: 'Enabled'
      sharedPrivateLinkResource: {
        privateLink: { id: environmentId }
        privateLinkLocation: location
        groupId: 'managedEnvironments'
        requestMessage: 'Front Door ${profileName} to the Container Apps environment'
      }
    }
  }
]

resource policy 'Microsoft.Cdn/profiles/securityPolicies@2024-02-01' = {
  parent: profile
  name: 'app-waf'
  properties: {
    parameters: {
      type: 'WebApplicationFirewall'
      wafPolicy: { id: waf.id }
      associations: [
        {
          domains: [{ id: empty(customDomainId) ? endpoint.id : customDomainId }]
          patternsToMatch: ['/*']
        }
      ]
    }
  }
}

resource routes 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-02-01' = [
  for (item, i) in destinations: {
    parent: endpoint
    name: item.name
    dependsOn: [origins[i], policy]
    properties: {
      originGroup: { id: groups[i].id }
      supportedProtocols: ['Http', 'Https']
      httpsRedirect: 'Enabled'
      forwardingProtocol: 'HttpsOnly'
      patternsToMatch: item.paths
      customDomains: empty(customDomainId) ? [] : [{ id: customDomainId }]
      linkToDefaultDomain: empty(customDomainId) ? 'Enabled' : 'Disabled'
      enabledState: enablePublicTraffic ? 'Enabled' : 'Disabled'
    }
  }
]

resource diagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'edge-logs'
  scope: profile
  properties: {
    workspaceId: workspaceId
    logs: [
      { category: 'FrontDoorAccessLog', enabled: true }
      { category: 'FrontDoorHealthProbeLog', enabled: true }
      { category: 'FrontDoorWebApplicationFirewallLog', enabled: true }
    ]
  }
}
