# Terraform implementation

The recorded baseline uses Terraform 1.13.5 and AzureRM 4.81.0. From this directory, run `terraform fmt -check -recursive`, `terraform init -backend=false -lockfile=readonly`, and `terraform validate` for local schema checks.

Choose the capacity profile in `profiles/`. Supply the existing resource group, Entra API client ID, and SQL administrator group name and object ID. SQL uses Entra-only authentication. Grant application data access using the reviewed SQL bootstrap after provisioning. [Deployment guide](../../docs/deployment-guide.md)
