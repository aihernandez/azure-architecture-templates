param zoneName string
param networkId string

resource zone 'Microsoft.Network/privateDnsZones@2024-06-01' = {
  name: zoneName
  location: 'global'
}

resource link 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = {
  parent: zone
  name: 'workload'
  location: 'global'
  properties: { registrationEnabled: false, virtualNetwork: { id: networkId } }
}

output id string = zone.id
