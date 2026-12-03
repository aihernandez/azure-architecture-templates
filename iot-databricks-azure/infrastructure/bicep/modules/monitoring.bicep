param name string
param location string
param tags object
param operationsEmail string
param serviceBusId string
param queueName string

resource logs 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: '${name}-logs'
  location: location
  tags: tags
  properties: { sku: { name: 'PerGB2018' }, retentionInDays: 30 }
}

resource insights 'Microsoft.Insights/components@2020-02-02' = {
  name: '${name}-insights'
  location: location
  kind: 'web'
  tags: tags
  properties: { Application_Type: 'web', WorkspaceResourceId: logs.id }
}

resource actionGroup 'Microsoft.Insights/actionGroups@2023-01-01' = {
  name: '${name}-operations'
  location: 'global'
  tags: tags
  properties: {
    groupShortName: 'tip-ops'
    enabled: true
    emailReceivers: [{ name: 'operations', emailAddress: operationsEmail, useCommonAlertSchema: true }]
  }
}

resource deadLetters 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: '${name}-deadletters'
  location: 'global'
  tags: tags
  properties: {
    description: 'An ingress message is in the Service Bus dead-letter queue.'
    severity: 2
    enabled: true
    scopes: [serviceBusId]
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    autoMitigate: true
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [{
        name: 'deadletters'
        criterionType: 'StaticThresholdCriterion'
        metricNamespace: 'Microsoft.ServiceBus/namespaces'
        metricName: 'DeadletteredMessages'
        dimensions: [{ name: 'EntityName', operator: 'Include', values: [queueName] }]
        operator: 'GreaterThan'
        threshold: 0
        timeAggregation: 'Maximum'
      }]
    }
    actions: [{ actionGroupId: actionGroup.id }]
  }
}

output insightsConnectionString string = insights.properties.ConnectionString
