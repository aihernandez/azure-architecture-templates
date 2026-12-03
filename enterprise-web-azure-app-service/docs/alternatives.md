# Architecture Alternatives — initial evaluation

**ADR-001 is Proposed; these are investigation options, not validated rankings.**

| Alternative | Potential benefit | Main trade-off / question |
|---|---|---|
| App Service / modular web app | Fewer runtime concerns and operational surfaces | Requires network/identity design; scaling must be checked |
| Azure Container Apps | Container-oriented packaging and scaling choices | Additional platform and deployment concerns |
| AKS / distributed microservices | Fine-grained autonomy where justified | Greater cost, cognitive and operational burden |

**Decision drivers:** ASR-COST, ASR-SECURITY, ASR-MAINTAINABILITY; ASR-RELIABILITY remains unknown. Evaluate region, real workload and organizational capacity before accepting a style. The IaC **models App Service as a demonstration**, not proof it is the best option.

**Provenance:** SRC-PROJECT-BRIEF; no outside source chapter or live pricing cited. Validate current provider facts when evaluating for production.
