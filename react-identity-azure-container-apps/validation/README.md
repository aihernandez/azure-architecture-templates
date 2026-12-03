# Validation

Bicep checks types, references, and sample inputs. The compiled ARM contract checker verifies SQL private DNS, route boundaries, phase-gated publication, and the minimum API replica count.

From the template root, run `bicep build infrastructure/bicep/main.bicep`, then `python validation/check_arm.py infrastructure/bicep/main.json`. Pass session-only synthetic IDs for `SQL_ENTRA_ADMIN_OBJECT_ID` and, for the workloads profile, `ACS_EMAIL_ROLE_DEFINITION_GUID` when compiling parameters offline.

## Before publishing

| Area | Expected Azure evidence |
| --- | --- |
| ARM preview | Reviewed phase-specific `what-if`, regional availability, capacity, network, and RBAC changes. |
| Ingress | API paths stay intact, SPA deep links work, direct access and forged headers are rejected, and WAF and TLS are active. |
| Identity and data | SQL, Blob, and Key Vault resolve privately. The API has the expected permissions, and the frontend cannot access application data. |
| Accounts and email | Sign-up, confirmation, password recovery, cookies, CSRF protections, session revocation, and outbox retry work. |
| Availability and recovery | Sessions survive replica changes, the outbox processes messages without traffic, and SQL and the protected key ring can be restored together. |

These Azure checks depend on the target subscription and application. [Deployment guide](../docs/deployment-guide.md)
