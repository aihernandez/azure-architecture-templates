# ADR-002 — Private connectivity and Entra identity

Status: Proposed; no human approval. ASRs: security, maintainability, cost, reliability.

The previous reference disabled public SQL access without providing a private path.
The implemented proposal adds VNet integration, separate private-endpoint subnet,
SQL/vault endpoints and DNS links in both dialects. Entra bearer authentication,
Entra-only SQL and a vault role bind access to identities rather than passwords.

Alternatives: public endpoints with firewall restrictions simplify networking but
miss the proposed private boundary; service endpoints offer a different boundary
and economics. Private endpoints add DNS/endpoint charges and operational work.

This proposal preserves authenticated public API ingress and unfiltered general
internet egress. It does not imply WAF, business authorization or disaster recovery.
The SQL app user is a separate reviewed data-plane change. No business workflow
or application is invented. Front Door remains conditional on threat/traffic needs.

Acceptance needs real Entra inputs, tenant assignment/scopes review, confirmed
workload/SLAs, full costs, plan/what-if comparison and observed security/data probes.
Sources: SRC-MS-VNET, SRC-MS-SQL, SRC-MS-APP-AUTH, SRC-MS-SQL-USER,
SRC-AZURERM-481. Local compiler results prove schema validity only.
