# Siniestros360 architecture

Siniestros360 coordinates auto-insurance claims for one insurer through a web operations console and two Android apps built with React and Capacitor. YARP handles HTTP and SignalR. The services own their databases and EF Core migrations.

## Services

| Service | Responsibility |
| --- | --- |
| Identity | User accounts, application credentials, and JWT issuance and refresh. |
| Claims | Claim references, status, and coverage. Uses CQRS for commands and queries. |
| Adjusters | Adjuster records, availability, and operational status. |
| Location | GPS positions in PostgreSQL/PostGIS, ordered by capture time with stale signal detection. |
| Dispatch | Persisted saga for assignment and reservations, including reassignment and compensation. |
| Policy | Asynchronous coverage checks against the configured provider. |
| SLA | Response deadlines and breach detection. |
| Documents | Authorization, metadata, and links to evidence objects stored in Blob Storage. |
| Operations | Read-side projections and SignalR updates to the operations console. |
| Gateway | YARP routes for the API and hubs. |

[Terraform service inventory](../infrastructure/terraform/services.json)

## Claims workflow

1. Claims records the incident and publishes a reference. Assistance can proceed while Policy verifies coverage.
2. Dispatch reserves an adjuster and persists saga state. Location supplies GPS positions and SLA tracks deadlines.
3. The adjuster records arrival, service, and completion. Documents stores evidence and Dispatch releases the reservation.
4. Operations consumes events and updates authorized clients. A deadline breach can trigger reassignment or an alert.

Each service maintains consistency in its own database. MassTransit uses an outbox and inbox where applicable. Read-side projections update asynchronously.

## Azure deployment

Traffic Manager uses geographic and priority DNS routing. Clients send HTTPS to the selected region's Application Gateway.

[![Multi-region Azure deployment](../diagrams/03-global-multiregion.png)](../diagrams/03-global-multiregion.png)

[Editable source](../diagrams/03-global-multiregion.drawio) · [SVG](../diagrams/03-global-multiregion.svg)

Application Gateway terminates TLS and reaches an internal AKS load balancer over HTTP. A private nginx proxy routes to each SPA and sends `/api` and `/hubs` to YARP. Migration Jobs finish before dependent application rollouts. The databases, bus, and object storage are managed services outside AKS.

[![Regional AKS deployment](../diagrams/04-regional-aks.png)](../diagrams/04-regional-aks.png)

[Editable source](../diagrams/04-regional-aks.drawio) · [SVG](../diagrams/04-regional-aks.svg)

## Client applications

The console shows claims, units, and alerts. Customers report and track incidents. Adjusters handle assignments and provide evidence. The interfaces use HTTP and SignalR through the same gateway.

[![Siniestros360 client applications](../diagrams/19-client-applications.png)](../diagrams/19-client-applications.png)

[Editable source](../diagrams/19-client-applications.drawio) · [SVG](../diagrams/19-client-applications.svg)

## Regional reference scope

The original ADR-009 defines independent regional data, local PostgreSQL HA and backups, and zone-redundant Blob Storage. Cross-region recovery requires data, object, and messaging replication and a tested failback procedure. Public operation also requires claim ownership and a single authorized writer during recovery.

Backend workloads use one replica per service under current session, SignalR, and migration constraints. Entra configures registrations and workload federation. Migrating user sign-in from the existing application JWT remains an application task. The Documents adapter uses a container SAS limited to 30 days. Rotate it in `regional-data` and re-apply `workloads` to load the changed configuration. [Publication and acceptance](../infrastructure/terraform/azure/README.md#publication-and-acceptance)

[Original Siniestros360 project](https://github.com/aihernandez/siniestros360) · [Microsoft Azure icons](https://learn.microsoft.com/en-us/azure/architecture/icons/) · [Artifact provenance](../provenance.json)
