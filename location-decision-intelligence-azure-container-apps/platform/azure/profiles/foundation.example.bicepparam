using '../foundation.bicep'

param namePrefix = 'ldilab'
param postgresAdminPassword = readEnvironmentVariable('LDI_POSTGRES_ADMIN_PASSWORD')
