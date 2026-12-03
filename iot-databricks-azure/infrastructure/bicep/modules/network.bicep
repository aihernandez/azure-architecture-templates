param name string
param location string
param addressPrefix string
param tags object

resource publicIp 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: '${name}-egress'
  location: location
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
  tags: tags
}

resource nat 'Microsoft.Network/natGateways@2024-05-01' = {
  name: '${name}-nat'
  location: location
  sku: { name: 'Standard' }
  properties: { publicIpAddresses: [{ id: publicIp.id }] }
  tags: tags
}

resource databricksNsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: '${name}-dbx'
  location: location
  tags: tags
}

var hostSubnet = 'dbx-host'
var containerSubnet = 'dbx-container'

resource network 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: '${name}-vnet'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: [addressPrefix] }
    subnets: [
      {
        name: hostSubnet
        properties: {
          addressPrefix: cidrSubnet(addressPrefix, 26, 0)
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: databricksNsg.id }
          delegations: [{ name: 'databricks', properties: { serviceName: 'Microsoft.Databricks/workspaces' } }]
        }
      }
      {
        name: containerSubnet
        properties: {
          addressPrefix: cidrSubnet(addressPrefix, 26, 1)
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: databricksNsg.id }
          delegations: [{ name: 'databricks', properties: { serviceName: 'Microsoft.Databricks/workspaces' } }]
        }
      }
      {
        name: 'functions'
        properties: {
          addressPrefix: cidrSubnet(addressPrefix, 26, 2)
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          delegations: [{ name: 'functions', properties: { serviceName: 'Microsoft.App/environments' } }]
        }
      }
      {
        name: 'postgres'
        properties: {
          addressPrefix: cidrSubnet(addressPrefix, 26, 3)
          delegations: [{ name: 'postgres', properties: { serviceName: 'Microsoft.DBforPostgreSQL/flexibleServers' } }]
        }
      }
      {
        name: 'private-endpoints'
        properties: { addressPrefix: cidrSubnet(addressPrefix, 26, 4), privateEndpointNetworkPolicies: 'Disabled' }
      }
    ]
  }
}

output networkId string = network.id
output databricksHostSubnet string = hostSubnet
output databricksContainerSubnet string = containerSubnet
output postgresSubnetId string = '${network.id}/subnets/postgres'
output functionSubnetId string = '${network.id}/subnets/functions'
output endpointSubnetId string = '${network.id}/subnets/private-endpoints'

module blobDns 'private-dns.bicep' = {
  name: '${name}-blob-dns'
  params: { zoneName: 'privatelink.blob.${environment().suffixes.storage}', networkId: network.id }
}

output blobDnsZoneId string = blobDns.outputs.id
