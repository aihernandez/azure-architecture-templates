# Security assessment — configured controls and remaining evidence

Both IaCs configure HTTPS/TLS 1.2, disabled FTP/basic deployment authentication,
Entra issuer/audience validation with HTTP 401 for anonymous requests, system
identity, Entra-only SQL, private SQL/vault endpoints and DNS, disabled public
data-service access, vault purge protection and a Secrets User assignment.

Control assumptions: public authenticated API ingress, single tenant, a dedicated
vault, non-overlapping private address space and an existing SQL administrator group.
App Service validates authentication; the application must enforce business roles.
Configure the Entra enterprise application assignment policy and delegated scopes
for actual actors before use. Tenant membership alone is not business authorization.

SQL contained-user bootstrap is separate from ARM deployment and has not run.
It grants only EXECUTE in schema app, with no db_owner or general table grants.
The script refuses a missing principal and an existing user with a different SID.
Review the client ID of the managed identity, not the API registration's client ID.

Remaining: threat model/data classification, business authorization and input
validation, secret inventory/rotation, restricted deployment operators, telemetry
redaction, origin/WAF decision, restore evidence and live negative/positive probes.
General internet egress remains unrestricted; no firewall is implied. Private
endpoints prevent public access but do not prove runtime authorization or isolation.

Sources: ASR-SECURITY; ADR-002; SRC-AZURERM-481, SRC-MS-VNET,
SRC-MS-SQL, SRC-MS-APP-AUTH, SRC-MS-SQL-USER. These are design references;
only observed execution records may verify system behavior.
