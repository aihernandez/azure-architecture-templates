# Location Decision Intelligence on Azure Container Apps

![Azure Container Apps](../assets/badges/container-apps.svg) ![Next.js](../assets/badges/nextjs.svg) ![.NET](../assets/badges/dotnet.svg) ![PostgreSQL](../assets/badges/postgresql.svg) ![Bicep](../assets/badges/bicep.svg)

A runnable portfolio application with three sites and a shared ASP.NET Core analysis engine. It compares synthetic locations, captures supporting evidence, and saves reports by product and browser session. [Run or deploy the application](platform/README.md)

## Use cases

- **MiCasa** compares home prices, commute times, walkable services, and outdoor noise. Missing data remains visible.
- **MiNegocio** compares locations for a café using rent, foot traffic, nearby competition, and transit access.
- **MiInversion** estimates operating income and yield under three vacancy scenarios.

## Azure architecture

The runnable template deploys three sites, an internal API, and private PostgreSQL. The Recommended reference diagram adds Front Door Premium and a separately deployed worker for real-data operation.

[![Recommended Azure topology with Front Door, Container Apps, and PostgreSQL](demo/assets/deployment-recommended.png)](demo/assets/deployment-recommended.png)

[Editable Recommended diagram](demo/diagrams/deployment-recommended.drawio) · [Azure portfolio deployment](platform/README.md#deploy-the-portfolio-to-azure)

| Service | Responsibility in the runnable template |
| --- | --- |
| MiCasa · Next.js | UI and backend-for-frontend for comparing homes. |
| MiNegocio · Next.js | UI and backend-for-frontend for comparing commercial spaces. |
| MiInversion · Next.js | UI and backend-for-frontend for scenario analysis. |
| Analysis API · ASP.NET Core | Calculates indicators and stores immutable reports per product and session. |
| PostgreSQL | Stores reports and evidence. Compose runs PostgreSQL locally, while Bicep provisions Azure Database for PostgreSQL Flexible Server with private access. |
| Azure Container Apps | Runs three HTTPS sites and an internally accessible API. |
| Azure Container Registry | Stores the API and shared web image. |
| Azure managed identity | Allows Container Apps to pull the images from the registry. |
| Azure Virtual Network | Provides delegated subnets for Container Apps and PostgreSQL. |
| Azure Private DNS | Resolves PostgreSQL on the private network. |
| Log Analytics | Collects Container Apps logs. |

## Dev, QA, and Prod

| Environment | Purpose | Configuration |
| --- | --- | --- |
| Dev | Develop and exercise all three user journeys. | Local Next.js and .NET, with reports saved to files. |
| QA | Validate routing, calculations, persistence, and session isolation. | Docker Compose runs three sites, the API, and PostgreSQL with synthetic data. |
| Prod | Deploy the portfolio application or assess the real-data reference topology. | Bicep supports the synthetic application. Real-data operation requires verified providers, identity integration, and Azure acceptance. |

Basic uses direct HTTPS ingress and colocates the API and worker. Recommended adds Front Door Premium with WAF and Private Link and scales the worker separately. The deployment diagrams describe the reference topology, including its proposed data and identity dependencies.

[![Basic Azure topology with three sites and a colocated API and worker](demo/assets/deployment-basic.png)](demo/assets/deployment-basic.png)

[Editable Basic diagram](demo/diagrams/deployment-basic.drawio)

## Infrastructure structure

```text
Location Decision Intelligence
├── Dev  → Local Next.js and .NET
├── QA   → Docker Compose with PostgreSQL
└── Prod → Azure portfolio deployment with Bicep

platform/
├── api/
├── web/
├── compose.yaml
└── azure/
    ├── foundation.bicep
    ├── workloads.bicep
    ├── grant-app.sql
    └── profiles/
        ├── foundation.example.bicepparam
        └── workloads.example.bicepparam
```

## C4 diagrams

### Level 1 · Context

[![C4 context for the three products and shared engine](demo/assets/context.png)](demo/assets/context.png)

[Editable source](demo/diagrams/context.drawio) · [SVG](demo/assets/context.svg)

### Level 2 · Containers

[![C4 containers for web sites, API, and proposed worker](demo/assets/containers.png)](demo/assets/containers.png)

[Editable source](demo/diagrams/containers.drawio) · [SVG](demo/assets/containers.svg)

### Level 3 · Backend components

[![C4 responsibilities for backend modules](demo/assets/components.png)](demo/assets/components.png)

[Editable source](demo/diagrams/components.drawio) · [SVG](demo/assets/components.svg)

## Validation and deployment

An HttpOnly cookie holds the browser session. Each site's backend-for-frontend sends the session identifier and a service key to its internal API. Reports are scoped to the requesting product and session. See the platform guide for local verification, Azure inputs, and checks to perform in the target subscription. [Platform guide](platform/README.md)
