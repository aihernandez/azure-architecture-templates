# Basic Bicep deployment and bootstrap

## Prepare inputs

Use a dedicated Azure resource group in the commercial cloud. The [example profile](../infrastructure/bicep/profiles/basic.example.bicepparam) illustrates `westus`, regional model deployments and a 1,536-dimension embedding contract. Verify both model versions, deployment SKUs, quota and data residency in the target subscription. The network uses `10.46.0.0/24`. Review address overlap or substitute centrally managed DNS zones before deployment into a connected estate.

Create or supply a single-tenant Entra API registration, a React SPA registration and a PostgreSQL administrator group. Agree on the API audience and delegated scope. Set `RAG_ENTRA_API_CLIENT_ID`, `RAG_POSTGRES_ADMIN_GROUP_NAME` and `RAG_POSTGRES_ADMIN_GROUP_ID` in the deployment shell. The deploying identity needs resource creation and the scoped ability to assign Azure roles. Use federation for the pipeline and Entra authentication for publication.

## Preview infrastructure

From the project root, compile the template and its example profile. After selecting the real subscription, group and permissions, use the preview to review resources and role assignments before an authorized deployment.

```powershell
az bicep build --file infrastructure/bicep/main.bicep --stdout
az deployment group what-if --resource-group $resourceGroup --parameters infrastructure/bicep/profiles/basic.example.bicepparam
```

App Service has an HTTPS endpoint with outbound VNet integration. PostgreSQL is VNet-integrated, and Blob and Azure OpenAI have private service access. For internal-only ingress, add an App Service private endpoint, DNS and a release runner with network access. Application Insights ingestion uses Entra-authenticated SDK calls. [App Service VNet integration](https://learn.microsoft.com/en-us/azure/app-service/overview-vnet-integration) · [Application Insights Entra authentication](https://learn.microsoft.com/en-us/azure/azure-monitor/app/azure-ad-authentication)

## Initialize and publish

1. Use a runner with private DNS and network access to PostgreSQL. As the configured Entra administrator, register the Web App's managed identity as a PostgreSQL role from the `postgres` database, using the principal ID output to bind the correct identity. Grant only the target schemas and operations it needs. Keep DDL and bootstrap privileges with the migration identity. [PostgreSQL managed identity](https://learn.microsoft.com/en-us/azure/postgresql/security/security-connect-with-managed-identity)
2. In `enterprisechat`, execute `CREATE EXTENSION IF NOT EXISTS vector` after Bicep adds `VECTOR` to `azure.extensions`. Apply the application migrations for authoritative records, vectors, history and the outbox. Align migrations with the configured embedding dimensions. Require PostgreSQL TLS with host verification and a refreshable Entra token in the application's connection pool. [Enable pgvector](https://learn.microsoft.com/en-us/azure/postgresql/extensions/how-to-use-pgvector)
3. Publish an ASP.NET Core package that serves the React build. The application owns API authentication and authorization using `AzureAd__TenantId` and `AzureAd__ClientId`. Require authenticated access to chat, history and data routes including downloads and mutations. Do not load private business data before that control is exercised. The package consumes the `Postgres__*`, `Blob__*` and `AzureOpenAI__*` settings from Bicep. Configure Azure Monitor telemetry with managed identity and omit document text, prompts, tool results and tokens from logs by default.
4. Start with synthetic PDFs, billing records and users in at least two business tenants. Run [the acceptance scenarios](architecture.md#acceptance-scenarios). For a release rollback use a previous package compatible with the schema. For a reindex, build a new index generation, switch after inspection, and hold the prior generation for a bounded rollback window subject to source access checks and retention policy.

## Validation

Local scope is the Basic Bicep ARM contract and parameter compilation, architecture state and diagram. Use `python validation/check_basic_arm.py <compiled-template.json>` after building `main.bicep` to a file. The check inspects flags and resources that a successful compilation alone cannot verify. Cloud preview, availability, quota, application scenarios and production targets require the selected environment and application package. Recommended extensions and Terraform parity remain pending at this depth.

[Bicep evidence](../validation/bicep-evidence.txt)
