# Deployment alternatives — not TOGAF transitions

`basic.yaml` and `recommended.yaml` are **two architecture implementation/cost profiles**, not Baseline vs Target TOGAF states. The same location/SKU/name-prefix must appear in corresponding Terraform `.tfvars`, Bicep `.bicepparam`, normalized cost inputs and infrastructure manifest. Profiles describe **quality/cost tradeoffs**, not automatic production SLAs. Update all four together when the design changes.
