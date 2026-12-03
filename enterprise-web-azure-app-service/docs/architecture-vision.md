# Enterprise Web — Architecture Vision

**Status:** Draft / illustrative; no customer sign-off. Source: SRC-PROJECT-BRIEF.

## Business outcome
Centralize operational workflows, approvals and reports. Intended stack: Azure-hosted ASP.NET Core, identity, SQL and observability; actual users/budget/workload/compliance are unknown.

## Drivers
- ASR-SECURITY: authentication, access control, network safety and encryption.
- ASR-MAINTAINABILITY: avoid needless distributed architecture and operating complexity.
- ASR-COST: compare Basic/Recommended with real estimator input/quote coverage.
- ASR-RELIABILITY: collect target SLO/RTO/RPO rather than assume it.

## Decision pending
ADR-001 compares App Service, Container Apps and AKS. Sample Terraform/Bicep demonstrate an **App Service option**, not an accepted architecture.

## Missing information
Actual traffic, data sensitivity, Entra login requirements, region, spending cap, RTO/RPO and deployment team ownership.

**Provenance:** DOC-VISION based_on SRC-PROJECT-BRIEF; illustrative architecture source only.
