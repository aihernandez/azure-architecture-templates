# Enterprise Web — Architecture Design Document

Status: draft illustrative reference, context revision 2. ADR-001 and ADR-002 are
proposed. No customer requirements or architecture approval are inferred.

## Goals and constraints
Demonstrate traceable architecture decisions and equivalent Azure infrastructure
for an authenticated .NET 10 application. Business workflows, load, budget,
data classification and recovery objectives need an owner. See intake.yaml.

## Structure and runtime
An internet client obtains an Entra bearer token and calls App Service over HTTPS.
App Service validates issuer/audience and requires authentication. Business roles
and authorization belong to the future application. Interactive server-side login
is outside this bearer-token baseline.

A delegated /26 subnet integrates App Service with a VNet. SQL and Key Vault use
private endpoints in a separate /27 subnet, private DNS zones and VNet links.
Their public access is disabled. Private destination traffic uses VNet integration;
route-all is false, so general internet egress is not filtered by an appliance.
The address plan is illustrative and must be reviewed for overlap before deployment.

SQL uses an owner-supplied Entra administrator group and Entra-only authentication.
The application has a system-assigned managed identity. A separate reviewed
SQL bootstrap creates its contained user with execution-only access to schema app.
Key Vault assigns that identity the Secrets User role at the reference vault scope.
Use a dedicated workload vault; narrower per-secret scope may be required by the
actual threat model. No production secrets are provisioned here.

Log Analytics and workspace-based Application Insights provide configuration for
telemetry. The application must supply instrumentation, schema migrations and
business authorization. No application source is included in this reference.

## Profiles and alternatives
Basic uses Linux B1 and SQL Basic; Recommended uses Linux P1v3 and SQL S0. Neither
name implies a measured SLO or production recommendation. ADR-001 compares App
Service, Container Apps and AKS; ADR-002 records private-network/identity tradeoffs.
Front Door/WAF is an optional target awaiting a threat/traffic justification.

## Quality and evidence
See validation/scenarios.yaml for measurable acceptance proposals. Authentication,
private connectivity and privilege checks have explicit pass criteria. Load and
recovery exercises specify measurements but cannot pass until targets are approved.
Local compilers validate syntax/provider schema; state/evidence.yaml binds their
logs to exact files. Runtime connectivity, grants, recovery and plan/what-if remain
unobserved. The parity report is partial, never inferred from compiler success.

## Costs and provenance
Manifest-driven cost requests include compute, database, monitoring, secrets,
private endpoints, DNS and egress. The owner estimator was located and connected;
App Service-only live DRAFT quotes exist, while whole-workload totals remain unpriced.
See cost-comparison.md, the source registry, dependency registry and lineage.
The authored ADD retains TPL-ADD; it is not falsely attributed to a TOGAF original.
