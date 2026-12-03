param suffix string
param apiPrincipalId string
param emailRoleDefinitionGuid string
param communicationName string

resource keyRing 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' existing = {
  name: 'st${suffix}/default/keys'
}

resource wrappingKey 'Microsoft.KeyVault/vaults/keys@2023-07-01' existing = {
  name: 'kv${suffix}/data-protection'
}

resource communication 'Microsoft.Communication/communicationServices@2025-09-01' existing = {
  name: communicationName
}

resource blobAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyRing.id, apiPrincipalId, 'Storage Blob Data Contributor')
  scope: keyRing
  properties: {
    principalId: apiPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId(
      'Microsoft.Authorization/roleDefinitions',
      'ba92f5b4-2d11-453d-a403-e96b0029c9fe'
    )
  }
}

resource keyAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(wrappingKey.id, apiPrincipalId, 'Key Vault Crypto Service Encryption User')
  scope: wrappingKey
  properties: {
    principalId: apiPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId(
      'Microsoft.Authorization/roleDefinitions',
      'e147488a-f6f5-4113-8e2d-b22465e65bf6'
    )
  }
}

resource emailAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(communication.id, apiPrincipalId, emailRoleDefinitionGuid)
  scope: communication
  properties: {
    principalId: apiPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', emailRoleDefinitionGuid)
  }
}
