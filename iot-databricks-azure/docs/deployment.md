# Provisioning and rollout

## Inputs

- Use an authorized Azure resource group in a region that supports Flex Consumption, Databricks Premium and the profile's storage and PostgreSQL SKUs. Reserve a non-overlapping IPv4 CIDR of `/23` or larger and confirm private DNS forwarding. Use an Azure deployment identity allowed to create role assignments. Register the needed resource providers in the target subscription, including Microsoft.App for Flex VNet integration.
- Supply `TIP_POSTGRES_PASSWORD` and `TIP_OPERATIONS_EMAIL` to the Bicep parameter file from the deployment environment. Basic also reads `TIP_KAFKA_BOOTSTRAP_SERVERS`, `TIP_KAFKA_INPUT_TOPIC` and `TIP_KAFKA_OUTPUT_TOPIC`. Rotate the PostgreSQL administrator through the database procedure and retain a separate runtime role. Do not retain compiled parameter JSON with live values.
- Pass `vaultOperatorObjectId` when the automation operator needs an explicit Key Vault role. Use the platform's secret injection path. Set `provisionNotificationApp` when hosting an independent TNH-compatible adapter. Otherwise, set `notificationUrl` for the external compatible endpoint and bootstrap its credentials in Databricks.

## Preview and provision

Run from this project directory with an authenticated Azure CLI and an existing resource group. Set `$resourceGroup` to the approved target and select `basic` or `recommended`.

```powershell
$profile = 'basic'
$params = "infrastructure/bicep/profiles/$profile.bicepparam"
az deployment group what-if --resource-group $resourceGroup --parameters $params
az deployment group create --resource-group $resourceGroup --parameters $params --mode Incremental
```

Review `what-if`, subscriptions, names, policies, role assignments and profile differences before the `create` command. Deploy profiles to separate resource groups. A change of Service Bus tier, workspace VNet or stateful resources requires a migration plan. When using existing Kafka, connect its network or allow the stable NAT egress and grant the relay/Databricks Kafka ACLs. Port `9093` is used by the Event Hubs Kafka endpoint.

## Bootstrap data and applications

1. **PostgreSQL.** From a runner with private connectivity, apply the authoritative TIIP PostgreSQL migrations and install the workflow-definition function. Create a restricted application login. Load one synthetic device, its routing metadata and an active workflow assignment. The sibling source contains the workflow-definition function and seed examples. It expects the operational schema to already exist.
2. **Unity Catalog.** Attach the workspace to the account's metastore. Use `accessConnectorId` for a storage credential, then create an external location for `abfss://managed@<lakeStorageAccount>.dfs.core.windows.net/`. Create the catalogs `dbkcat_tip_bronze_<env>` and `dbkcat_tip_silver_<env>` with distinct managed locations under the authorized root. Make `tiip.checkpoints` and a restricted quarantine volume in Bronze. The checkpoint path must match `/Volumes/<bronze>/tiip/checkpoints/kafka`. Provision privileges for the chosen `run_as` service principal. Grant only its required use, create/modify, volume and credential permissions. [Managed identity configuration](https://learn.microsoft.com/en-us/azure/databricks/connect/unity-catalog/cloud-storage/azure-managed-identities).
3. **Secrets and transport.** Create a Databricks-backed scope named `kvtnstiptam-app`, which `KeyVaultClient` reads with `dbutils`. Seed `tiip-db-*`, the Kafka config and registry (`source-data-streaming`, `processedIotDataPublishing`) and TNH settings from an authorized runner. The provisioned Azure RBAC vault supplies secrets to that bootstrap process. With existing Kafka, provide the relay's `kafka-ca-pem`, `kafka-client-cert` and `kafka-client-key` in Key Vault. For Databricks, upload `ca.pem`, `service.cert` and `service.key` to `/Volumes/<bronze>/ssl_certificates/ssl/kafka/tiip/qa/` after its bundle-created volume exists. The code uses the `qa` directory suffix for both environments, so keep credentials separate per catalog.
4. **Event Hubs option.** Before deploying that job, change the sibling code's mTLS-only reader, producers and health checks to support Entra OAuth. Configure a Unity Catalog service credential from the Access Connector and grant the job `ACCESS` on the credential. Use the `telemetry-raw` and `telemetry-processed` hubs. Publish from the relay using a Kafka client with its managed identity and the Event Hubs scope. Verify all five headers and confirm the applicable credential path for Spark production as well as consumption. Use a fresh checkpoint and a documented cutover offset when changing backends. [Databricks authentication](https://learn.microsoft.com/en-us/azure/databricks/connect/streaming/kafka/authentication).
5. **Function packages.** Publish the real HTTP ingest and Service Bus relay projects with Entra-authenticated deployment tooling. The private relay and optional private adapter require a runner that can reach the app and SCM addresses via private DNS. The `.bicep` files create hosts and settings. The packages must supply the routes, trigger, provider validation, Kafka publishing, settlement behavior and notification code. Treat TLS, authorization and the `202` contract as release checks. Keep trigger concurrency within broker and downstream limits. For scale testing, confirm that the queue-scoped Receiver can scale adequately. Microsoft documents that accurate namespace runtime counts can require a narrowly scoped management read grant.
6. **Databricks bundle.** In `tip-databricks`, set the target host, run identity, approved job compute policy and operations email. Deploy with the continuous job paused until dependencies are ready. Run the bundle bootstrap and register processors with the project-provided workflow. Run `tiip_health_check`, then start the continuous job and verify processing. Configure job failure/backlog routing on the actual target and complete the [acceptance cases](architecture.md#acceptance).

```powershell
databricks bundle validate -t dev
databricks bundle deploy -t dev
databricks bundle run tiip_bronze_bootstrap -t dev
databricks bundle run tiip_health_check -t dev
databricks bundle run tiip_streaming -t dev
```

## Recovery

On an ingestion incident, pause the relay trigger and retain its queue while repairing the broker path. On a processing incident, pause the streaming job, retain its checkpoint and inspect offsets and the Azure/Databricks error signals. Restore the previous Function package or Databricks bundle revision through the normal release process. Reconcile whether a notification was delivered before replaying. Redirect production sender traffic only after synthetic flow and recovery checks succeed. Validate the rollback path and data retention before using real telemetry.
