# SOC2 overlay (System and Organization Controls 2)

> `/setup-project` appends this to `ai/business-compliance.md` when SOC2 is in the project's constraints (Phase 4.4b.1). Criteria: AICPA 2017, points of focus revised 2022. Checked 2026-12.

## Scope

An audit report, not a law and not a certificate. Business buyers ask for it before they sign. It is confidential: share it under an NDA, never publicly.

- **Type 1**: the controls exist on a date. A stepping stone.
- **Type 2**: they worked over a period, usually 6 to 12 months. What buyers want, less than a year old.

| Criteria | Include when |
|---|---|
| **Security** (CC1 to CC9) | always |
| **Availability** | you promise uptime |
| **Confidentiality** | customers give you confidential data |
| **Processing Integrity** | wrong results hurt the customer: money, health, supply |
| **Privacy** | you want personal data handling attested |

Most B2B products take the first three. **The auditor tests what your own policy says**, over the whole period: write only what you will do, then keep the evidence.

## What engineering has to run

- **Access**: MFA and single sign-on for everything that reaches production. Named accounts. Access reviewed on the schedule you wrote (quarterly is usual). Leavers removed the same day. Admin rights granted for a time, not for good.
- **Change**: every production change has a ticket, a reviewer who is not the author, tests and a way back. Branch protection enforces it. Emergency changes are reviewed after.
- **Logs**: central, tamper-evident, kept for the period and more. Alerts on failed logins, new privileges, bulk reads, with proof someone looked.
- **Vulnerabilities**: scan, fix within your written days per severity, yearly penetration test, dependency scanning.
- **Vendors**: a list with risk, their own report, an agreement and an incident clause; checked yearly.
- **Incidents**: a plan tested yearly, reviews written, actions **closed**.
- **Encryption**: at rest and in transit, keys managed and rotated. Include the analytics copy and backups.
- **People**: background checks where lawful, signed policies, yearly training, a yearly risk assessment.

**If in scope.** Availability: recovery time and loss targets per system, a restore actually tried, a status page. Processing integrity: input checks, reconciliation, failed jobs followed up. Confidentiality: data classes, NDAs, deletion at contract end with proof. Privacy: overlaps `gdpr.md`.

## The audit

A CPA firm signs it. Small specialist firms suit a first report. Tools that collect evidence all year save most of the work; they do not run the controls.

## Anti-patterns (secure enough, fail SOC2)

- Someone fixed production by hand and left no ticket.
- A shared admin account or key.
- Access reviews skipped, former staff still in.
- An emergency or service account with no MFA that nobody watches.
- "We have backups", never restored.
- Incident actions never closed.
- Controls that run the week before the auditor comes.
- A trust page that says all data is encrypted when one store is not.
- A policy that says quarterly and a practice that is yearly.
- A vendor added by another team with no review.

## Cross-references

`gdpr.md` for the Privacy criteria, `pci-dss.md` for cards, `hipaa.md` for health: one set of evidence serves them. `iso-27001.md` is planned, not shipped. Authority: aicpa-cima.com.
