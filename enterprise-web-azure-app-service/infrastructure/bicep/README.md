# Bicep implementation

The baseline compiler is Bicep 0.48.1. From this directory, run `bicep build main.bicep` and run `bicep build-params` for each file in `profiles/`. Supply `ENTRA_CLIENT_ID`, `SQL_ENTRA_ADMIN_NAME`, and `SQL_ENTRA_ADMIN_OBJECT_ID` as environment variables. For local compilation use synthetic identifiers. For a real deployment use the application registration and administrator group from the target tenant.

The resource group must already exist. This template provisions private endpoints and DNS, and sets Key Vault RBAC. SQL contained-user grants are a separate data-plane step. [Deployment guide](../../docs/deployment-guide.md) · [IaC parity](../../validation/iac-parity.md)
