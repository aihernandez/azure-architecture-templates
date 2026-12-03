# Deploy Siniestros360 to Azure

This package includes the original project's Terraform stages and environment profiles. Supply real environment inputs and matching container images from one Siniestros360 release. [Architecture](../../../docs/architecture.md) · [Environment profiles](environments/README.md)

## Prerequisites

- Terraform 1.17.1, Azure CLI, and `kubelogin`. The lock files pin provider versions. Local validation requires Python 3.12 or later.
- An authorized subscription, deployment permissions for resource creation and RBAC, and an AKS administrators group. Register `Microsoft.Network`, `Microsoft.ContainerService`, `Microsoft.ContainerRegistry`, `Microsoft.DBforPostgreSQL`, `Microsoft.ServiceBus`, `Microsoft.Storage`, `Microsoft.KeyVault`, `Microsoft.OperationalInsights`, `Microsoft.Insights`, `Microsoft.ManagedIdentity`, and `Microsoft.PolicyInsights`. The optional tenant stage needs `Microsoft.AzureActiveDirectory`.
- An authorized DNS zone and trusted PFX covering the `api`, `insured`, `adjuster`, and `tower` hosts. Supply the certificate and password via protected `TF_VAR_tls_pfx_base64` and `TF_VAR_tls_pfx_password` settings. Restrict access to state and saved plans.
- A private runner with appropriate DNS and network access in each regional deployment for data, workloads, and ACR. The VNet includes a runner subnet, NAT, and a Storage service endpoint. Supply the runner and connectivity separately. Verify regional availability and quotas.
- Authorized administrators in the workforce and customer tenants. Configure sign-in flows, app consent, and redirect URIs for the target environment.

## Apply order

Pick [Dev](environments/dev/README.md), [QA](environments/qa/README.md), or [Prod](environments/prod/README.md). Its `profile.json` lists stages, variables, backends, and state keys.

| Order | Root | Scope |
| --- | --- | --- |
| 1 | [bootstrap](bootstrap/terraform.tf) | Creates restricted state storage with Entra authentication. Start with local state in a protected environment-specific copy. |
| 2 | [platform](platform/main.tf) | Creates private ACR and the regional platforms. Exposes `regions` and `registry`. |
| 3, optional | [tenant](tenant/main.tf) | Creates External ID when an appropriate customer tenant is needed. Finish administrator onboarding separately. |
| 4 | [identity](identity/main.tf) | Registers APIs, SPAs, and optional native clients. |
| 5, per region | [regional-data](regional-data/terraform.tf) | Creates nine database roles and grants, PostGIS, evidence container, service secrets, and ingress certificate. |
| 6, per region | [workloads](workloads/terraform.tf) | Runs migrations and deploys services, YARP, SPAs, private ingress, network policy, and telemetry. |
| 7 | [edge](edge/main.tf) | Applies regional Application Gateway and WAF, DNS, and Traffic Manager with publication disabled. |

After bootstrap, add `backend "azurerm" {}` to the Terraform block in its deployment copy and migrate with `terraform init -migrate-state -backend-config=backend.tfbackend`. Keep both states protected during the migration. After platform deployment, add its runner subnet IDs to `allowed_subnet_ids` and re-apply the bootstrap copy. Use one state key per regional data and workload instance. [Prepare inputs and review a stage](environments/README.md#initialize-and-review-a-stage)

## Application images

The workloads stage needs ten backend images including YARP, nine migration images, and three frontend images. It also needs pinned images for the nginx proxy and an OpenTelemetry Collector with the `azuremonitor` exporter. Use digests or immutable release tags in the target ACR.

Run the release planner from the [original Siniestros360 repository](https://github.com/aihernandez/siniestros360) on an authorized Linux-container runner. The nginx base for the SPAs must support UID 101 and port 8080.

```powershell
python infrastructure/scripts/build_images.py --registry $registryHost --release $releaseId `
  --sdk $dotnetSdkImage --runtime $aspnetRuntimeImage `
  --node $nodeImage --nginx $nginxImage --output $releaseVariablesPath
```

Add `--build` to build and `--build --push` to publish with `AcrPush`. Pass the resulting JSON after the regional vars file. It supplies `release_id`, `service_images`, `migration_images`, and `frontend_images`. Set `proxy_image` and `collector_image` in the regional inputs. Use a new immutable release ID for migration changes and verify that the Jobs finish.

## Publication and acceptance

Keep `enable_public_traffic`, `application_readiness_confirmed`, and `ownership_routing_confirmed` false during initial deployment. Verify private DNS, access roles, TLS, migrations, messaging, evidence storage, and SignalR from the authorized network. Delegate the DNS zone and validate edge routes before opening traffic. [Regional reference scope](../../../docs/architecture.md#regional-reference-scope)

## Local validation

Run `python infrastructure/scripts/check_terraform.py` from this template's root. The command checks formatting and profiles, initializes with `-backend=false`, validates provider schemas, and runs mock-provider plans. [Offline evidence](../../../validation/offline.json) · [Terraform provider mocking](https://developer.hashicorp.com/terraform/language/tests/mocking)
