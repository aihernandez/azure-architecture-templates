# Siniestros360 on Azure Kubernetes Service

![Azure](../assets/badges/azure.svg) ![Kubernetes](assets/kubernetes.svg) ![Terraform](../assets/badges/terraform.svg) ![.NET](../assets/badges/dotnet.svg) ![React](../assets/badges/react.svg)

Terraform template for the Azure infrastructure behind Siniestros360, an auto-insurance claims platform with nine .NET microservices, a YARP gateway, and three React clients. Deployments use images from the original project. [Architecture and service ownership](docs/architecture.md) · [Deployment guide](infrastructure/terraform/azure/README.md)

## Use cases

- Receive claims, assign adjusters, and show progress in real time.
- Coordinate policy validation, response deadlines, and evidence through events.
- Reproduce a private regional AKS stack with separate state, identity, networking, and monitoring for each environment.

## Azure architecture

Azure DNS and Traffic Manager select a regional endpoint. HTTPS reaches a regional Application Gateway with WAF and continues to the private AKS load balancer. Each region owns its application data, messaging, and monitoring. [Global and regional views](docs/architecture.md#azure-deployment)

[![Azure components and regional dependencies](diagrams/20-azure-components.png)](diagrams/20-azure-components.png)

[Editable source](diagrams/20-azure-components.drawio) · [SVG](diagrams/20-azure-components.svg)

| Azure service | Responsibility |
| --- | --- |
| Azure Kubernetes Service | Runs nine services, YARP, three SPAs, the private proxy, migrations, and OpenTelemetry Collector. |
| Azure Container Registry Premium | Stores release images with private access and profile-specific replication. |
| Azure DNS | Publishes the site and API hostnames under a delegated zone. |
| Azure Traffic Manager | Selects endpoints using nested Geographic and Priority profiles. |
| Azure Application Gateway | Terminates TLS and forwards to the internal load balancer. |
| Azure Web Application Firewall | Applies prevention, hostname checks, and the publication block. |
| Azure Load Balancer | Provides the internal Kubernetes ingress address. |
| Azure Virtual Network | Provides subnets for AKS, ingress, PostgreSQL, private endpoints, and runners. |
| Azure Network Security Group | Filters traffic to the Application Gateway subnet. |
| Azure NAT Gateway | Provides outbound addresses to AKS and runner subnets. |
| Azure Public IP | Gives the regional entry point and NAT stable addresses. |
| Azure Private Link | Provides private access to ACR, Service Bus, Blob Storage, and Key Vault. |
| Azure Private DNS | Resolves private endpoints within each regional network. |
| Azure Database for PostgreSQL Flexible Server | Hosts nine logical databases per region. Location uses PostGIS. |
| Azure Service Bus Premium | Carries integration events for eight services. |
| Azure Blob Storage | Stores claim evidence. A separate account stores Terraform state. |
| Azure Key Vault | Stores per-service configuration and the edge certificate. AKS mounts service configuration through CSI. |
| Microsoft Entra ID | Authenticates AKS administrators, federates workload identities, and supports workforce app registrations. |
| Microsoft Entra External ID | Provides customer tenant and app registration infrastructure for the planned OIDC integration. |
| Azure managed identities | Authorize AKS, image pulls, services, and certificate retrieval. |
| Azure Policy | Integrates policy enforcement with AKS. |
| Azure Monitor | Collects diagnostics and routes database, messaging, and ingress alerts. |
| Log Analytics | Stores Azure resource and container logs. |
| Application Insights | Receives application telemetry from OpenTelemetry. |

## Dev, QA, and Prod

| Environment | Regions | Purpose |
| --- | --- | --- |
| [Dev](infrastructure/terraform/azure/environments/dev/README.md) | Mexico Central | Integrate services with isolated data and check migrations, network access, and messaging. |
| [QA](infrastructure/terraform/azure/environments/qa/README.md) | Mexico Central | Validate a release candidate using the artifacts planned for Prod. |
| [Prod](infrastructure/terraform/azure/environments/prod/README.md) | Central US, France Central, Mexico Central, and Chile Central | Reproduce the regional reference scenario with independent data and state. |

## Infrastructure structure

```text
infrastructure/
├── scripts/
│   ├── check_terraform.py
│   └── test_environment_profiles.py
└── terraform/
    ├── services.json
    └── azure/
        ├── bootstrap/
        ├── platform/
        ├── tenant/
        ├── identity/
        ├── regional-data/
        ├── workloads/
        ├── edge/
        ├── modules/{regional,identity,edge}/
        └── environments/{dev,qa,prod}/
```

Each environment supplies inputs, backend examples, and a stage manifest. The data and workload stages use one state key per region. [Deployment order](infrastructure/terraform/azure/README.md#apply-order) · [Environment profiles](infrastructure/terraform/azure/environments/README.md)

## C4 diagrams

### Level 1 · Context

[![Claims participants and external systems](diagrams/01-context.png)](diagrams/01-context.png)

[Editable source](diagrams/01-context.drawio) · [SVG](diagrams/01-context.svg)

### Level 2 · Containers

[![Microservices, clients, and data ownership](diagrams/02-service-landscape.png)](diagrams/02-service-landscape.png)

[Editable source](diagrams/02-service-landscape.drawio) · [SVG](diagrams/02-service-landscape.svg)

### Level 3 · Claims components

[![Commands, queries, persistence, and events inside Claims](diagrams/06-internal-claims.png)](diagrams/06-internal-claims.png)

[Editable source](diagrams/06-internal-claims.drawio) · [SVG](diagrams/06-internal-claims.svg)

## Validation and deployment

WAF and Traffic Manager keep public traffic disabled until Azure acceptance, the Entra sign-in migration, and regional claim ownership are addressed. Terraform 1.17.1 validated all seven roots and three modules. Twenty mock-provider plans and two profile checks passed. [Deployment guide](infrastructure/terraform/azure/README.md) · [Offline evidence](validation/offline.json) · [Provenance](provenance.json)
