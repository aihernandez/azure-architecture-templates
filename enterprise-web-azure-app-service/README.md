# Enterprise Web on Azure App Service

![Azure App Service](../assets/badges/app-service.svg) ![.NET](../assets/badges/dotnet.svg) ![Bicep](../assets/badges/bicep.svg) ![Terraform](../assets/badges/terraform.svg)

Infrastructure templates for an internal ASP.NET Core portal with Microsoft Entra ID. The template provides two capacity profiles, private access to data and secrets, and local validation. Supply the business application and its database schema separately. [Architecture vision](docs/architecture-vision.md) · [Evidence](state/evidence.yaml)

## Use cases

- Internal operations portals, approvals, and reporting for staff and administrators.
- Transactional applications that need private connectivity to SQL and secrets.
- Comparing two starting capacity levels before confirming demand, budget, and recovery objectives.

## Azure architecture

App Service authenticates incoming HTTPS traffic with Entra ID. VNet integration, private endpoints, and private DNS connect the application to Azure SQL and Key Vault. Application Insights sends telemetry to Log Analytics. The deployment diagram shows Front Door and WAF as a possible extension.

[![Enterprise Web on App Service with private SQL and Key Vault](diagrams/deployment.png)](diagrams/deployment.png)

[Mermaid source](diagrams/deployment.mmd) · [Architecture design](docs/architecture-design.md)

| Azure service | Responsibility |
| --- | --- |
| Azure App Service | Hosts the ASP.NET Core application on Linux and validates access tokens. |
| App Service plan | Sets compute capacity for the selected profile. |
| Microsoft Entra ID | Issues portal tokens and authenticates SQL access. Supply the application registration and SQL administrator group. |
| Azure managed identities | Give the application access to SQL and Key Vault. |
| Azure SQL Database | Stores transactional data with Entra-only authentication and private network access. |
| Azure Key Vault | Stores secrets and grants access through RBAC. |
| Azure Virtual Network | Separates App Service integration from the private endpoint subnet. |
| Azure Private Link | Connects to SQL and Key Vault through private endpoints. |
| Azure Private DNS | Resolves private SQL and Key Vault names inside the VNet. |
| Application Insights | Receives telemetry from the instrumented portal. |
| Log Analytics | Stores and queries telemetry. |

## Dev, QA, and Prod

Give each environment a separate resource group, VNet, SQL database, vault, name prefix, and identities.

| Environment | Purpose | Starting configuration |
| --- | --- | --- |
| Dev | Integrate workflows and schema changes with synthetic data. | Basic capacity, development Entra registration, and isolated resources. |
| QA | Validate the release candidate, including token validation, private DNS, and access permissions. | Recommended capacity. Match Prod when testing load or recovery. |
| Prod | Serve business users and transactional data. | Recommended as a starting point. Confirm region, capacity, and recovery objectives. |

| Capacity profile | App Service | Azure SQL |
| --- | --- | --- |
| [Basic](profiles/basic.yaml) | B1 | Basic |
| [Recommended](profiles/recommended.yaml) | P1v3 | S0 |

## Infrastructure structure

```text
Enterprise Web
├── Dev  → Basic starting profile, development inputs
├── QA   → Recommended starting profile, validation inputs
└── Prod → Recommended starting profile, confirmed production inputs
```

Choose one IaC implementation for each environment.

```text
infrastructure/
├── manifest.yaml
├── bicep/
│   ├── main.bicep
│   └── profiles/{basic,recommended}.bicepparam
├── terraform/
│   ├── main.tf
│   ├── network.tf
│   ├── outputs.tf
│   ├── variables.tf
│   ├── versions.tf
│   └── profiles/{basic,recommended}.tfvars
└── sql/bootstrap.sql
```

| Entry point | Scope |
| --- | --- |
| [Bicep main](infrastructure/bicep/main.bicep) | Application, data, RBAC, monitoring, and private networking. |
| [Terraform main](infrastructure/terraform/main.tf) | Application, data, RBAC, and monitoring. |
| [Terraform network](infrastructure/terraform/network.tf) | VNet, subnets, private endpoints, and DNS. |
| [SQL bootstrap](infrastructure/sql/bootstrap.sql) | Data permissions for the application identity. |

[Bicep guide](infrastructure/bicep/README.md) · [Terraform guide](infrastructure/terraform/README.md) · [IaC parity](validation/iac-parity.md)

## C4 diagrams

### Level 1 · Context

Staff and administrators use the portal, with authentication provided by Microsoft Entra ID.

[![Enterprise Web C4 context](diagrams/c4-context.png)](diagrams/c4-context.png)

[Editable source](diagrams/c4-context.drawio) · [SVG](diagrams/c4-context.svg)

### Level 2 · Containers

The planned ASP.NET Core application connects to SQL, Key Vault, and Azure Monitor. Components depend on the business application.

[![Enterprise Web C4 containers](diagrams/c4-containers.png)](diagrams/c4-containers.png)

[Editable source](diagrams/c4-containers.drawio) · [SVG](diagrams/c4-containers.svg)

## Validation and deployment

Both Bicep profiles compiled and Terraform passed local provider validation. Before enabling a real environment, supply the Entra inputs, instrument the application, deploy the schema, and grant SQL permissions. Verify token handling, private DNS, least-privilege access, and recovery in the destination environment. [Deployment guide](docs/deployment-guide.md) · [Security assessment](docs/security-assessment.md) · [Acceptance scenarios](validation/scenarios.yaml)
