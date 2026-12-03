using '../main.bicep'

param environment = 'prod'
param profile = 'recommended'
param streamBackend = 'eventHubs'
param addressPrefix = '10.74.4.0/22'
param operationsEmail = readEnvironmentVariable('TIP_OPERATIONS_EMAIL')
param postgresPassword = readEnvironmentVariable('TIP_POSTGRES_PASSWORD')
