using '../workloads.bicep'

param environmentName = readEnvironmentVariable('LDI_CONTAINER_ENVIRONMENT')
param registryName = readEnvironmentVariable('LDI_REGISTRY_NAME')
param pullIdentityName = readEnvironmentVariable('LDI_PULL_IDENTITY')
param webImage = readEnvironmentVariable('LDI_WEB_IMAGE')
param apiImage = readEnvironmentVariable('LDI_API_IMAGE')
param bffKey = readEnvironmentVariable('LDI_BFF_KEY')
param databaseConnectionString = readEnvironmentVariable('LDI_POSTGRES_CONNECTION_STRING')
