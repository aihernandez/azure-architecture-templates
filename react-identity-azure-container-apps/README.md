# React and ASP.NET Core Identity on Azure Container Apps

![Azure Container Apps](../assets/badges/container-apps.svg) ![React](../assets/badges/react.svg) ![.NET](../assets/badges/dotnet.svg) ![Bicep](../assets/badges/bicep.svg)

A staged Bicep template to host a React/Vite frontend and an ASP.NET Core Identity API on one HTTPS origin. Supply compatible frontend and API container images to run the account flows. [Architecture](docs/architecture-design.md) · [Local evidence](validation/README.md)

## Use cases

- Self-service applications with local accounts, email confirmation, and password recovery.
- Portals that manage users and roles and need to serve a frontend and API on one origin.
- Applications that share session keys between replicas and send transactional email through a SQL outbox.

## Azure architecture

Front Door Premium with WAF sends `/api` and `/api/*` to the API without caching and all other traffic to React/nginx. Private Link connects Front Door to Container Apps. The API uses private endpoints for SQL, Blob, and Key Vault.

[![React and ASP.NET Core Identity on Azure Container Apps](assets/deployment.png)](assets/deployment.png)

[Editable source](diagrams/deployment.drawio) · [SVG](assets/deployment.svg)

| Azure service | Responsibility |
| --- | --- |
| Azure Front Door Premium | Provides the HTTPS origin and routes requests to the frontend or API. |
| Azure Web Application Firewall | Applies security rules at the public origin. |
| Azure Container Apps | Runs the React/nginx SPA and ASP.NET Core API in a private environment. |
| Azure Container Registry | Stores frontend and API images. |
| Azure SQL Database | Stores accounts, profiles, tasks, and the mail outbox. |
| Azure Blob Storage | Stores the shared Data Protection key ring. |
| Azure Key Vault | Protects the key ring with a versioned RSA key. |
| Azure Communication Services | Authorizes and processes the API's email requests. |
| Azure Email Communication Services | Hosts the verified email domain and senders. |
| Microsoft Entra ID | Authenticates SQL administrators and managed identities. ASP.NET Core Identity manages portal accounts. |
| Azure managed identities | Separate image pulls from the application's data, key, and email access. |
| Azure Virtual Network | Separates the application and private endpoint subnets. |
| Azure Private Link | Connects Front Door to the origin and provides private access to SQL, Blob, and Key Vault. |
| Azure Private DNS | Resolves names for SQL, Blob, and Key Vault private endpoints. |
| Application Insights | Receives application telemetry. |
| Log Analytics | Centralizes diagnostics and telemetry. |

## Dev, QA, and Prod

| Environment | Purpose | Inputs |
| --- | --- | --- |
| Dev | Integrate the SPA and API, test migrations, and verify the outbox. | Synthetic data, development origin, and test email recipients. |
| QA | Validate sign-in, account recovery, session continuity, and private connectivity. | QA domain and sender. Exercise the same routes, controls, and image digests planned for Prod. |
| Prod | Serve real accounts and send transactional email. | Verified domain and sender, dedicated identities and data, QA-approved digests, and a reviewed Bicep what-if. |

Each environment has its own resource group and passes through the same Bicep stages.

| Stage | Resources and actions |
| --- | --- |
| `foundation` | Creates networking, data, registry, email, telemetry, and the Front Door endpoint. |
| `workloads` | Creates Container Apps and loads the images and identities. Public routes stay disabled while SQL access and Private Link are prepared. |
| `publish` | Enables the public routes and the API's `/ready` probe after dependencies are verified. |

## Infrastructure structure

```text
Portal Identity
├── Dev  → Dev inputs  → foundation → workloads → publish
├── QA   → QA inputs   → foundation → workloads → publish
└── Prod → Prod inputs → foundation → workloads → publish
```

```text
infrastructure/
├── manifest.yaml
└── bicep/
    ├── main.bicep
    ├── modules/{access,apps,data,edge}.bicep
    └── profiles/
        ├── example.bicepparam
        └── workloads.example.bicepparam
```

[main.bicep](infrastructure/bicep/main.bicep) coordinates the network, registry, email, monitoring, and Front Door stages. The modules manage [RBAC](infrastructure/bicep/modules/access.bicep), [Container Apps](infrastructure/bicep/modules/apps.bicep), [private data services](infrastructure/bicep/modules/data.bicep), and [Front Door routing](infrastructure/bicep/modules/edge.bicep). [Resource inventory](infrastructure/manifest.yaml) · [Environment inputs](docs/deployment-guide.md#prepare-the-environment)

## C4 diagrams

### Level 1 · Context

[![Identity portal users, administrators, and email integration](assets/c4-context.png)](assets/c4-context.png)

[Editable source](diagrams/c4-context.drawio) · [SVG](assets/c4-context.svg)

### Level 2 · Containers

[![Identity SPA, API, and data dependencies](assets/c4-containers.png)](assets/c4-containers.png)

[Editable source](diagrams/c4-containers.drawio) · [SVG](assets/c4-containers.svg)

### Level 3 · API components

[![Identity account endpoints, persistence, and outbox worker](assets/c4-components.png)](assets/c4-components.png)

[Editable source](diagrams/c4-components.drawio) · [SVG](assets/c4-components.svg)

## Validation and deployment

Local ARM contract checks cover SQL private DNS, route patterns, staged publication, and API replicas. Azure acceptance includes Private Link approval, SQL bootstrap, WAF routing, session reuse across replicas, and email delivery. [Deployment guide](docs/deployment-guide.md) · [Validation](validation/README.md)
