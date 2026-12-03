# IoT Databricks architecture

## Products

IoT Databricks receives industrial-device events, routes registered devices to configured workflows, archives admitted telemetry in Delta and raises alerts. The scope is one IoT platform. Producers and operations are the two external audiences. A dashboard or realtime viewer consumes the existing processed stream if needed. The gateway and TNH implementation were unavailable in the input repository. Region, throughput, retention requirements and RTO/RPO remain open. The Basic and Recommended settings are candidate starting points.

![C4 system context](../assets/context.png)

## Applications

The public **Ingest Function** authenticates providers, validates source and size, maps provider IDs to internal device IDs, constructs a stable event ID and returns `202` after Service Bus acknowledges. The **Relay Function** reads `telemetry-ingress`, preserves the event ID, sends the message through a Kafka-compatible producer and completes the Service Bus message after a broker acknowledgment. Databricks is the owner of workflow evaluation and device admission. PostgreSQL owns device registration, routing, workflow definitions and operational alerts. TNH, or an adapter hosted in the optional Function App, owns business delivery. Azure Monitor and Databricks Jobs notify operators about failures.

![C4 containers](../assets/containers.png)

## Stack

Bicep provisions .NET 10 isolated Functions on Flex Consumption, Azure Service Bus over AMQP, Databricks Premium with VNet-injected classic compute, Unity Catalog access via an Access Connector, ADLS Gen2, PostgreSQL Flexible Server 16, Key Vault, and Application Insights with Log Analytics. The local bundle selects Databricks Runtime 17.3 LTS for development. Validate availability, runtime and VM policy for the destination before publishing. Kafka mTLS is the source baseline. In the Event Hubs option the Kafka endpoint uses Entra OAuth and Azure roles. The tenant's supported Unity Catalog credential and client-library combination must be confirmed for producer and consumer.

## Data

The message body is the source JSON. Service Bus application properties carry `uuid`, `device_unique_id`, `data_source_code`, `device_timestamp` and `gateway_received_at`. Set `MessageId` to the stable event ID. The relay maps those five properties to UTF-8 Kafka headers and keeps the raw body as the record value. Use the internal device ID as Kafka key when per-device order matters. Contract consumers must tolerate late events. PostgreSQL contains workflow metadata and audit records. Delta holds admitted raw and derived telemetry, plus the checkpoint volume and a configured quarantine location. Retain offsets and reconcile the stored `uuid` when replaying. Keeping every upstream raw payload would require an archival path before admission.

## Runtime

1. On transient publication failure, the relay leaves delivery unsettled for retry. Service Bus sends persistent failures to its DLQ after the configured delivery limit. Schema errors can be dead-lettered with a reason using manual settlement. Keep DLQ repair under an operator and preserve the original event ID across replay.
2. The Spark listener validates the headers, resolves device eligibility, writes admitted data to Bronze, runs workflows and writes Silver and the configured processed stream. Unmapped or unroutable devices populate the existing worklist. Enable and monitor the separate Databricks quarantine for malformed Kafka records.
3. A crash after Kafka acknowledges and before the relay settles can redeliver. Deduplicate sensitive effects with a durable key derived from event `uuid`, workflow and action. Persist the alert and notification request atomically when using a PostgreSQL outbox. For a delivery provider with a request-id contract, use the same key on repeated sends. With an ambiguous delivery response and without provider idempotency, reconcile before resending.
4. Before enabling business dispatch, make Bronze failure block dependent side effects. The current runtime logs the Bronze failure and continues, and optional geofencing can produce early alerts. Decide which geofence events require a raw record and cover that path before enabling geofencing in the rollout.

![C4 components](../assets/components.png)

## Security

Use per-source credentials at the ingestion endpoint and resolve identity from controlled source mappings. Run only authenticated HTTPS routes. Scope Service Bus Send and Receive to the queue, and Event Hubs access to the relevant hub. The relay and optional notifier have private ingress. The ingest app is publicly reachable for external devices. Protect its authentication and abuse controls in the package and ingress policy before connecting real devices. The Databricks workspace control plane uses its authenticated public URL and the job compute has no public IP. Deploying behind a front-end private workspace endpoint requires a separate corporate DNS and client access design.

Key Vault uses Azure RBAC. Bootstrap the Databricks secret scope independently through an authorized pipeline. Push trusted certificates into a restricted Unity Catalog volume for existing Kafka. Do not log raw credentials or unnecessary personal telemetry. Give the job principal scoped catalog, schema and volume grants and use a dedicated PostgreSQL application role.

## Deployment

The [Basic deployment](../assets/deployment-basic.png) uses an existing Kafka service and authenticated public endpoints for the lake, Functions host storage, Key Vault and Service Bus Standard. PostgreSQL has delegated VNet integration and the relay has a private endpoint. Connect to the existing Kafka network through approved peering, routing and DNS, or the broker's approved endpoint with the template's stable NAT egress.

The [Recommended deployment](../assets/deployment-recommended.png) uses private endpoints for Service Bus Premium, Event Hubs Standard, host storage, ADLS and Key Vault. A dedicated PostgreSQL subnet stays private. A shared private messaging DNS zone resolves both namespaces. A workspace and network are deployed independently per environment. The recommended profile improves network isolation and storage redundancy. The infrastructure remains single-region and PostgreSQL HA must be evaluated against the required recovery objectives and supported SKUs. [Deployment guide](deployment.md).

## Acceptance

| Claim | Evidence required in an authorized environment |
|---|---|
| Intake and workflow | Send one synthetic event for a registered, routable device with an active workflow. Correlate the same `uuid` through the queue, Kafka, Bronze, Silver, an audit record and one test notification. |
| Recovery | Force a relay stop after publish and before completion. Confirm redelivery with the same `uuid` and one business notification. Malformed messages reach the applicable DLQ or quarantine with the expected reason. |
| Raw data prerequisite | Deny the Bronze test write. Confirm that the dependent business notification does not occur. Include the geofence route if enabled. |
| Network and operations | From the runtime network, confirm private DNS and permitted data-plane routes. Inject a synthetic DLQ item and confirm receipt of the operational alert. |

The scope and trade-offs are recorded in [the decisions](../decisions/README.md). Evidence of local design and Bicep verification is in [validation](validation.md).
