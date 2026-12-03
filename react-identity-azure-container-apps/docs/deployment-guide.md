# Staged deployment

Use [the architecture design](architecture-design.md) and the operational guidance for your application image. Compile Bicep and review the stage-specific `what-if` before each authorized deployment.

## Prepare the environment

Use a separate resource group per environment and a dedicated identity for publishing images. Verify regional support for Front Door Private Link, the SQL SKU, network ranges, data retention, and Communication Services geography. Supply the SQL administrator group name and its object ID through `SQL_ENTRA_ADMIN_OBJECT_ID`. Use a runner with private DNS and endpoint access.

If you configure `publicHostname`, use the same hostname from the first stage and complete Front Door DNS validation. For email, use `AzureManagedDomain` and its `donotreply` sender or use a verified custom domain and enabled sender. Keep both email resources in the same geography. [Front Door domain](https://learn.microsoft.com/en-us/azure/frontdoor/standard-premium/how-to-add-custom-domain) · [Email domain](https://learn.microsoft.com/en-us/azure/communication-services/quickstarts/email/add-custom-verified-domains)

## Apply stages in order

Work under `infrastructure/bicep`. Copy the parameter examples inside `profiles/` to keep their relative `using` path. Use a prefix of three to nine lowercase letters or digits. Keep the prefix, region, network, and domains consistent across stages. Deploy in incremental mode at resource group scope.

1. **`foundation`** uses `profiles/example.bicepparam`. It creates the network, data services, ACR, mail resources, monitoring, and Front Door endpoint. Use `registryHost` to publish both application images and record their digests. Confirm that ACR accepts ARM audience tokens. Review `emailDomainId` and the sender. Apply app migrations from the authorized network using a migration identity. [Managed identity image pulls](https://learn.microsoft.com/en-us/azure/container-apps/managed-identity-image-pull)
2. **`workloads`** uses `profiles/workloads.example.bicepparam`. Supply ACR-relative references for `workload.apiImage` and `workload.webImage`. Set `ACS_EMAIL_ROLE_DEFINITION_GUID`, the verified sender, and narrow trusted proxy CIDRs. The API starts with a process probe and public routes stay disabled. Approve the Container Apps Private Link request and allow time for RBAC propagation.
3. **Prepare SQL and the initial administrator.** Identify the API service principal through `apiPrincipalId`. If using `CREATE USER ... WITH SID, TYPE = E` in the `identity` database, use the identity's client ID converted to a binary SID. Check the application migrations and grant the permissions below. Run the application's temporary administrator bootstrap privately and remove its credentials afterward. Verify `/ready` from the private network. If private DNS is unavailable on the runner, use `curl --resolve api-fqdn:443:10.0.0.10 https://api-fqdn/ready` with the actual `apiPrivateHostname` and `containerAppsPrivateIp` outputs. [SQL CREATE USER](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-user-transact-sql)
4. **`publish`** changes the environment phase after readiness passes. It enables API health probes and Front Door routes. Test account flows from the canonical hostname. Keep the phase at `publish` during routine application updates. During an incident, return to `workloads` to disable public routes while keeping the containers available. An incremental deployment at `foundation` skips the app modules and may unlink mail.

```powershell
az deployment group what-if --resource-group rg-identity-dev --parameters profiles/dev.bicepparam
az deployment group create --resource-group rg-identity-dev --mode Incremental --parameters profiles/dev.bicepparam
```

## Runtime SQL permissions

Assign table-level access through a database role. A separate migration identity retains DDL and migration history permissions.

| dbo tables | Runtime role permissions |
| --- | --- |
| `AspNetUsers`, `AspNetRoles`, `AspNetUserRoles`, `AspNetUserClaims`, `AspNetRoleClaims`, `AspNetUserLogins`, `AspNetUserTokens`, `Profiles`, `TodoItems`, `EmailOutbox` | `SELECT`, `INSERT`, `UPDATE`, `DELETE` |
| `EmailOutcomes` | `SELECT`, `INSERT`, `DELETE` |
| `SecurityAudit` | `INSERT` |

Verify that Communication Services offers the `EmailStatusUpdateOperational` diagnostic category. [Email logs](https://learn.microsoft.com/en-us/azure/communication-services/concepts/analytics/logs/email-logs)

## Verify and maintain

Follow the [validation matrix](../validation/README.md). Before reverting to an earlier image digest, verify schema compatibility. Restore SQL, the Blob key ring, and Key Vault key versions together. Recreating the API changes its system-assigned principal, so verify SQL and RBAC grants. Record the Bicep revision, inputs, `what-if`, and deployment for each environment.
