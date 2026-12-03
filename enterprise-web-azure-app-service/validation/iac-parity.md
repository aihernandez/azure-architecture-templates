# Terraform / Bicep parity assessment

Status: **partial**. Source configuration was cross-checked; local provider validation
and compilation are recorded in state/evidence.yaml. No Terraform provider plan,
ARM what-if, deployment or runtime-equivalence result exists. Do not mark passed.

| Concern | Terraform | Bicep | Current assessment |
|---|---|---|---|
| Linux hosting / .NET 10 | plan + linux_web_app | serverfarms + sites | Same configured runtime and profile SKUs |
| Profiles | B1/Basic; P1v3/S0 | B1/Basic; P1v3/S0 | Canonical bindings checked by CLI |
| Identity/authentication | auth_settings_v2, system identity | authsettingsV2, system identity | Same tenant issuer, audience, 401, token store disabled |
| Network | network.tf, separate delegated/PE subnets | VNet inline subnets | Same 10.42.0.0/16, /26 integration, /27 endpoints |
| DNS/private endpoints | for_each sql/vault + zone groups | loops sql/vault + zone groups | Same targets and private zones in Azure public cloud |
| SQL | azuread_administrator; public disabled | administrators; public disabled | Entra-only, existing admin group; data-plane bootstrap separate |
| Vault role | Key Vault Secrets User by role name | built-in role GUID | Same built-in role, principal and vault scope |
| Vault controls | RBAC, purge protection, 7-day soft delete | same properties | Public disabled, default deny, no service bypass |
| Monitoring | 30-day workspace and Insights | same resources | SDK instrumentation still application-owned |
| Publishing | FTP/basic deploy auth false | ftp/scm credential policies false | Same configured restriction |

Intentional implementation differences: Bicep declares the administrator principal
as Group; Terraform resolves the supplied group object. Bicep uses environment()
for issuer/SQL suffix, while Terraform uses public-cloud names. Both references are
supported for Azure public cloud only; sovereign environments need a separate review.
Terraform accepts tags; Bicep baseline fixes the same default tags. API defaults and
provider-generated properties still require a plan/what-if comparison.

Cloud closure: compare planned IDs, dependency ordering, SKU/capacity, identity,
DNS-zone links, endpoint group IDs, auth, public access, roles, retention and outputs;
run the security/data scenarios. A parity claim requires current validation evidence
with scope semantic_parity targeting both main files and this report, not just a
compiler log. Record deviations and cost implications instead of assuming equality.
