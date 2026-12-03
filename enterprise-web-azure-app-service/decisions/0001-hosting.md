# ADR-001 — Azure managed hosting strategy

- **Status:** Proposed. No human approval recorded.
- **Context:** Demonstrate a secure Azure enterprise web architecture with two cost profiles and equivalent Terraform/Bicep. Workload size and target SLO are unknown.
- **Drivers:** ASR-SECURITY, ASR-MAINTAINABILITY, ASR-COST, ASR-RELIABILITY.
- **Alternatives:** App Service; Container Apps; AKS-based service architecture. Compare runtime/deployment simplicity, observability, security and operating cost after workload data exists.
- **Recommendation:** Use App Service as the **initial demonstrator**, while retaining the choice as Proposed. Evaluate Container Apps before acceptance.
- **Consequences:** Managed hosting can simplify delivery, but the reference now configures identity/private data paths under proposed ADR-002; application deployment, actual SQL grants, optional Front Door and recovery evidence remain pending. Larger SKU alone does not ensure availability.
- **Confirmation:** collect business traffic/RTO/RPO/budget and run real IaC/operational tests; quote each candidate rather than guess.
- **Provenance:** SRC-PROJECT-BRIEF; template style inspired by SRC-MADR, local template TPL-ADR. No Microsoft skill execution claimed.
