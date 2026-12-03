# Proposed architecture decisions

## ADR-TIP-001 · Service Bus plus a Kafka-compatible stream

Keep a durable ingress queue and use a Function to hand off accepted deliveries to the stream required by Databricks. Direct HTTP-to-Kafka would remove a hop but would tie availability of the webhook to the broker. Using Service Bus alone would require a new Spark source and offset/replay semantics. Existing Kafka minimizes changes. Event Hubs avoids standing up a separate Kafka service for new Azure environments and requires OAuth and compatibility verification. Revisit if every provider can use a single native ingestion path or if measured lag makes the extra hop unacceptable.

## ADR-TIP-002 · Separate business and operational delivery

Use the existing TNH contract for business notifications and Azure Monitor plus Databricks Jobs for operators. A proprietary TNH dependency can be removed with an adapter that owns the delivery keys and provider responses. Calling providers directly from micro-batches increases coupling and complicates retries and reconciliation. Introduce a transactional PostgreSQL outbox when independent business dispatch is needed. Verify Bronze gating and durable idempotency before enabling real contacts.

## ADR-TIP-003 · Two Bicep deployment profiles

Use Basic for synthetic validation of the integration with existing Kafka. Use Recommended when private data services are required, with a native Event Hubs option. A shared workspace would reduce cost but mixes runtime access and operational blast radius. Separate environments isolate routes, identities, catalogs and checkpoints. Validate region, SKU, policy and data classification before approving a deployment. Neither profile currently models cross-region recovery.
