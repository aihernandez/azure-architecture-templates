# Basic vs Recommended — cost coverage and observed pricing

The owner estimator 1.0.0 was located in the sibling Cotizador kit, reviewed and pinned
by content hashes. The adapter uses its actual request schema. Full architecture
requests preserve seven cost components and remain **unpriced/incomplete**.

Live Retail API queries on 2026-10-26 produced **App Service plan only** drafts:

| Item | Basic | Recommended |
|---|---|---|
| Linux App Service | B1 | P1v3 |
| Declared illustrative hours/month | 730 | 730 |
| App Service-only DRAFT USD/month | 12.41 | 113.15 |
| SQL profile | Basic | S0 |
| Complete architecture monthly total | Unknown | Unknown |
| Availability/performance target proven | No | No |

These are partial capacity prices, not budgets or whole-architecture estimates.
Actual estimator outputs: ../costs/quotes/*.app-plan-only.DRAFT.json; exact rates,
query timestamps and meter evidence are in the adjacent evidence JSON files.
No prices are implemented or calculated in Architecture Engine itself.

Coverage still needed: SQL capacity/storage/backup rules, monitoring ingestion and
retention, Key Vault operations, both private endpoints and processed bytes, private
DNS zones/queries, outbound traffic, environments, support/taxes/discount exclusions.
SQL DTU candidates returned non-primary-region flags that the current estimator
rejects. Private Link billing uses Global meters despite deployment in eastus;
DNS includes global/tiered meters. Those need explicit unit/region mapping and the
skill's supported calculator workflow where its retail client cannot safely quote.
Do not weaken its checks or treat missing components as free.

The actual unknown usage inputs remain null in profiles and requests. Complete
meter/usage selections, review coverage using the estimator checklist, generate a
full draft, then obtain a real reviewer attestation before a VERIFIED snapshot.
The estimate sources and limits are recorded in the [cost artifacts](../costs/README.md).
