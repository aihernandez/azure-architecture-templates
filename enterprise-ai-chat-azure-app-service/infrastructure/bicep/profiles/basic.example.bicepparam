using '../main.bicep'

param namePrefix = 'enterprisechat'
param location = 'westus'
param entraApiClientId = readEnvironmentVariable('RAG_ENTRA_API_CLIENT_ID')
param postgresAdminGroupName = readEnvironmentVariable('RAG_POSTGRES_ADMIN_GROUP_NAME')
param postgresAdminGroupObjectId = readEnvironmentVariable('RAG_POSTGRES_ADMIN_GROUP_ID')

// Verify the exact model/version/SKU availability in your subscription before previewing.
param chat = {
  model: 'gpt-5.1'
  version: '2025-11-13'
  sku: 'Standard'
  capacity: 1
}
param embeddings = {
  model: 'text-embedding-3-small'
  version: '1'
  sku: 'Standard'
  capacity: 1
}
param embeddingDimensions = 1536
