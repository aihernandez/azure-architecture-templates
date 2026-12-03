# Validation and evidence

Local checks are reproducible with tools/verify_iac.py. The canonical evidence ledger
is ../state/evidence.yaml; each observed record names its scope, tool/version, UTC
execution time, log hash and exact input hashes. Changed inputs invalidate that record.
Compiler evidence covers syntax/provider schema only. logs and current CLI output
are the source of truth; this document does not manufacture a successful run.

validation/scenarios.yaml defines proposed measurable acceptance and outstanding
workload targets. Cloud authentication, connectivity, SQL grants, application behavior,
provider plan/what-if, performance and recovery are not_run. No production readiness
claim follows from a passing local state validator.

Costs have actual Retail API discovery and App Service-only DRAFT pricing, with
separate request/evidence files under costs/. No human quote approval or complete
workload total exists. Parity remains partial as documented in iac-parity.md.
