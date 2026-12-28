---
purpose: The cost rules with their detectors and the providers that have no budget API. Read for a cost audit or a guardrail.
---

# FinOps principles, in full

What `.claude/rules/finops-principles.md` leaves out.

- **A unit price** names its SKU or tier and an as-of date; **a usage figure** is measured, a stated target, or an explicit guess. The three labels of the rule are the only ones.
- **Tags** go on at creation, through the shared module. **Retention** ships in the change that creates the store.
- **A deviation threshold** is derived from trailing history or the declared cost per unit, shown inline, before a detector is installed.
- **Guardrails are code.** Where the provider has no API for one (DigitalOcean Spend Alerts, a provider-side spend cap), the runbook records the value and its read-back: documentary, never counted as armed.
- **Shared cost** is divided by a declared basis only; unallocated spend is a headline percentage.
- **Outside production** prefer a hard bound (quota, policy, TTL) to an alert. Detect anomalies per dimension and on rate of change.
- Show cost as a driver tree from a business unit to billed dimensions, unit cost beside revenue per unit. A commitment's expiry is an owned decision. Alerts use the observability pack's routing.
  `NOT DERIVABLE` items are the instrumentation backlog.

## Enforcement

Detectors (V570–V589 in `proof-oracles.md` § FinOps); anything not listed is review only (`@cost-architect` for design, `@cost-reviewer` for diffs; both installed with the finops pack).

- Budgets, anomaly monitors, non-prod bounds, suppressions, pre-merge estimate — `guardrail-scan` §1–§7.
- Allocation tags — `allocation-scan` §1–§4. Paid dependencies and schedules — `spend-path-scan` §1–§6.
- Retention of what the app writes — `storage-growth-scan` §1–§4 (IaC lifecycle is infrastructure's). Egress — `egress-trace` §1–§5.
- Dated prices and undated money in docs — `candidate-pricing` §0–§4. Labels, reconciliation, amortisation — `bill-lane.py` (`NOT-RUN (no billing export)` without one).
- Every row passes [`refute-before-report.md`](refute-before-report.md) with [`precedents/finops.md`](precedents/finops.md) under `@cost-reviewer`; agent-side, not CI, unless a team adds the steps.
