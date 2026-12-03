# Deployment guide

## Local validation

Use Terraform 1.13.5 and Bicep 0.48.1 for the recorded baseline. Run `terraform fmt -check -recursive`, `terraform init -backend=false -lockfile=readonly`, and `terraform validate` from `infrastructure/terraform/`. Build `main.bicep` and both Bicep profiles with the native Bicep CLI. For offline parameter compilation, use synthetic GUIDs and a test group display name in the environment variables. [Bicep guide](../infrastructure/bicep/README.md) · [Evidence](../state/evidence.yaml)

## Deployment inputs and review

Choose one IaC implementation per environment. Supply an existing Azure subscription and resource group, unique names, an existing single-tenant Entra API registration, and an Entra SQL administrator group. Confirm regional availability, capacity, network ranges, permissions, and budget.

- Terraform inputs: `resource_group_name`, `entra_client_id`, `sql_entra_admin_name`, and `sql_entra_admin_object_id`. Use `TF_VAR_*` or an approved configuration store.
- Bicep profiles read `ENTRA_CLIENT_ID`, `SQL_ENTRA_ADMIN_NAME`, and `SQL_ENTRA_ADMIN_OBJECT_ID`. SQL uses Entra authentication.

Run a Terraform plan or ARM what-if in the target subscription. Review it against [IaC parity and checks](../validation/iac-parity.md) before approval.

## Data plane and application

After provisioning, resolve the App Service managed identity's client ID in Entra. The output `web_principal_id` or `webPrincipalId` supplies its object ID. Confirm the relationship and connect to the `appdata` database as the SQL Entra administrator from a runner with private network and DNS access. Review and populate the [SQL bootstrap](../infrastructure/sql/bootstrap.sql) before execution. SQL public access stays disabled.

Deploy the business application and schema separately. Configure `ConnectionStrings__AppDatabase` with managed identity and `KeyVault__VaultUri`. The sample role supports stored procedures in schema `app`. Grant only the permissions required by the deployed application. Configure token acquisition, deployment federation, a protected Terraform state backend, rollback, and migration recovery before production.

Record the results of SCN-AUTH, SCN-PRIVATE-DATA, and SCN-LEAST-PRIVILEGE in the target environment. Load and recovery tests require a confirmed workload and availability or recovery objectives. [Scenarios](../validation/scenarios.yaml)
