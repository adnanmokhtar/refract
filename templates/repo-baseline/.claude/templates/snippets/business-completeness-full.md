---
purpose: Which judge and detector proves each business rule, and the review checklist. Read when a status, money, an invariant or a whole cycle is built or reviewed.
---

# Business completeness, in full

What `.claude/rules/business-completeness.md` leaves out: who proves each rule, and what a review cites.

| The change holds | Proved by | The review cites |
|---|---|---|
| A status column | `lifecycle-scan` (`status-graph.py` exit 0), judged by `@workflow-integrity` | the graph and the verdict; no trap or unguarded illegal edge open on a money entity |
| An aggregate invariant, ORM models | `@domain-model-auditor`, which builds the enforcement register | the register; none NOWHERE on money, inventory or balance |
| Money, tax, ledger, report | `pricing-rule-scan`, `tax-invoice-scan`, `ledger-scan`, `report-scan` | each one's coverage block; a bare "clean" is not a result |
| An action a user takes forward | `check-business-coverage` | the pairs: inverse, resend, status and exit for each, or a written exemption |

By reading: status shown while an async operation runs, a way on from every error, an action in every empty state, an end to every flow across people, funnel events, an audit log, the denied path per role.

- This pack owns the money RULE. The arithmetic, the column type, the wire value and a race on a balance belong to code-quality, database, backend and security when installed (`governance/ownership.json`).
- An exemption is argued only after reading `ai-patterns/missing-counterparts.md § What half-cycles actually cost`.
- A lift from button copy is measured on this product, never taken from elsewhere.

## Enforcement

- `/audit-business`: the whole repo (six detectors, class ledger, every row refuted, a verdict) or one feature (the three judges plus the detector rows on its files).
- `/business-fix`: closes findings, failing first; stops for the business decisions (rounding, tax point, business zone, metric, retention).
