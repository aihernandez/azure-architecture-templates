# Infrastructure implementations

Bicep and Terraform configure Linux App Service with Entra token validation, a managed identity, SQL with Entra-only authentication, Azure Key Vault, private endpoints and DNS, and telemetry. Each implementation targets an existing resource group and provides Basic and Recommended capacity profiles.

Use the [Bicep guide](bicep/README.md) or [Terraform guide](terraform/README.md) and follow the [deployment guide](../docs/deployment-guide.md) for the Azure inputs, SQL bootstrap, and acceptance checks. The local evidence covers compilation and validation. Supply the business application and schema separately. [Resource inventory](manifest.yaml)
