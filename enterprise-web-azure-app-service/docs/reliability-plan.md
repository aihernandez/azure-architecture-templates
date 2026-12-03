# Reliability Plan — targets unresolved

**ASR-RELIABILITY:** availability, RTO, RPO and peak traffic are unknown. Basic/Recommended currently differ only in service tiers, **not** in failure-domain strategy. No zone redundancy, failover, multi-region recovery or recovery drill included.

## Plan
Capture measurable SLO and failure scenarios; evaluate zone/region redundancy, DB backup/restore and failure modes against cost. Design recovery and observability, then implement both IaCs and update cost assumptions. Execute real recovery tests only after authorized deployment, storing evidence ID, version, timestamp and results.

**Status:** Design gap. Never label Recommended as highly available merely because the SKU costs more.
