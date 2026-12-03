# Validation and remaining proof

| Layer | Reason and closure condition | Current evidence |
|---|---|---|
| Bicep compilation | New Azure resource types, dependencies and conditional configuration must compile. Both parameter files must resolve using synthetic inputs. | Bicep CLI 0.48.1. The main build and both profiles compiled locally. The [receipt](../validation/bicep-local.txt) records the ARM output and parameter assertions. |
| Architecture Engine | Canonical references, proposed decisions, C4 bindings and exports must agree. | See the Architecture Engine checks below. |
| Cloud deployment | Azure policy, regional SKU availability, routing, DNS and identity are only observable in the target subscription. | Pending authorized Azure `what-if` and resource validation. |
| Runtime integration | Single synthetic workflow verifies the hops, redelivery and Bronze dependency that static checks cannot exercise. | Pending application packages, schema, authentication changes as applicable, and an authorized target. See [acceptance](architecture.md#acceptance). |

## Architecture Engine checks

Run from the Architecture Engine folder with its Python environment. Supply `$project` as the absolute path of this project and `$drawio` as the installed draw.io Desktop executable.

```powershell
python -m tools.diagrams $project --drawio-executable $drawio
python tools/arch.py validate $project
python tools/arch.py design-check $project
python tools/arch.py check-docs $project
```

The [render manifest](../diagrams/render-manifest.json) records actual exports. The [author review](../state/review.yaml) binds the inspected content and records results against the Architecture Engine diagram reference. Terraform parity is outside the Bicep scope. Cloud deployment, live notification delivery, production sizing and billing remain unverified.
