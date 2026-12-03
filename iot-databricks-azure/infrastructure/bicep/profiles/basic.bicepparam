using '../main.bicep'

param environment = 'dev'
param profile = 'basic'
param streamBackend = 'existingKafka'
param addressPrefix = '10.74.0.0/22'
param kafkaBootstrapServers = readEnvironmentVariable('TIP_KAFKA_BOOTSTRAP_SERVERS')
param kafkaInputTopic = readEnvironmentVariable('TIP_KAFKA_INPUT_TOPIC')
param kafkaOutputTopic = readEnvironmentVariable('TIP_KAFKA_OUTPUT_TOPIC')
param operationsEmail = readEnvironmentVariable('TIP_OPERATIONS_EMAIL')
param postgresPassword = readEnvironmentVariable('TIP_POSTGRES_PASSWORD')
