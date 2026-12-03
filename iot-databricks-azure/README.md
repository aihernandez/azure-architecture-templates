# IoT Databricks

Architecture Engine project for receiving IoT telemetry through Azure Functions and Service Bus, processing it in Databricks, and delivering operational and business alerts.

| Deliverable | Location |
|---|---|
| Architecture, risks and acceptance | [Architecture design](docs/architecture.md) |
| Azure rollout and workspace bootstrap | [Deployment guide](docs/deployment.md) |
| Editable C4, Azure deployment views and exports | [Diagram index](diagrams/README.md) |
| Bicep entry point and profiles | [main.bicep](infrastructure/bicep/main.bicep) · [Basic](infrastructure/bicep/profiles/basic.bicepparam) · [Recommended](infrastructure/bicep/profiles/recommended.bicepparam) |
| Architecture decisions and current evidence | [Decisions](decisions/README.md) · [Validation](docs/validation.md) |

## Security & Infrastructure Delivery

Use Basic for an isolated pilot with an available Kafka broker. Recommended uses private endpoints for data services and defaults to Event Hubs for a new Azure environment. It provisions the infrastructure for the Event Hubs option. The original Databricks Kafka client and health checks require the authentication changes listed in the deployment guide before that option can run.

Azure role assignments, least-privilege application identities, private routing and the two message-settlement points are part of the review. Keep passwords and certificates in approved secret stores. Review and run Azure `what-if` for the target subscription before the authorized deployment. The workspace, SQL schema, function packages and notification credentials have different bootstrap steps. [Deployment gates and recovery](docs/deployment.md).

The scope is Bicep and design. Region, capacity, real data and notification provider access remain to be verified. No cloud quote was prepared. Continuous Databricks compute and network egress are cost drivers. Recommended adds Premium Service Bus, Event Hubs when selected, private endpoints and higher storage/database tiers.
