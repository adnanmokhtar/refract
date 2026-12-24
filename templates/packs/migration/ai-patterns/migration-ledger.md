---
name: migration-ledger
description: "Pattern: the migration ledger. One row per V1 feature: its shape, its statuses, the fields each status needs, and who may change them."
kind: ai-pattern
pack: migration
---

# Pattern: Migration ledger

> **Hard rule.** Each V1 feature has one row, changed in the same PR as the work it records. A row that says more than the repo can prove is a defect: `done` with no recorded parity run, a test path that does not exist, a shadow with no report.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Migration`)
>
> - **Ledger**: `ai/migration/ledger.md`
> - **Where the feature list came from**: `<extracted>`
> - **Owner of the migration**: `<extracted>`

## The file

One fenced YAML list. Scripts read each row from its `- id:` line and the indented `key: value` lines under it: keep that shape, one field per line. `/find-and-fix` may use a slug as the id.

```yaml
  - id: F001
    feature: report-orders
    status: in-progress
    tier: standard
    phase: 4
    owner: <a person>
    v1_path: Reports/views.py:report_orders
    v2_path: src/reports/orders/handler.ts      # a real file, or <unmapped>
    v1_commit_pinned: 7a3b9c1
    contract: ai/migration/contracts/report-orders.md
    plan: ai/migration/plans/report-orders.md
    parity_tests: tests/parity/report-orders/
    parity_runs:                                # newest first
      - id: 2026-04-26T14:22Z
        result: pass
        v1_commit: 7a3b9c1
    audit: ai/migration/audits/report-orders.md
    porter_agent_id: <run id>                   # never the auditor's
    gaps_in: 3
    gaps_closed: 3
    dependencies: [get-user]                    # another repo: <repo>:<feature>
    notes: |
      <short; what a reader must know>
```

## Statuses

Two sets of words for one journey. The phased commands write the left column; `/port-feature`'s traffic steps write the right one (field `status:` or `state:`; scripts read both).

| `status` | Traffic state | Means | Needs, besides `feature` and `v1_path` |
|---|---|---|---|
| `unverified` | `V1-only` | nothing is trusted yet; every scan resets to this | nothing |
| `in-progress` | `In-progress` | being ported | `v1_commit_pinned`; above trivial also `contract`, `plan` |
| `pending-review` | | heavy, finished, waiting for a person | `reviewer_approval: <name>@<iso>` before it may become `done` |
| `done` | `V2-shadow` or later | matches V1 | `v2_path`, `parity_tests`, a recorded passing run at the pin (trivial: the project's own tests), `gaps_in` = `gaps_closed` |
| | `V2-shadow` | V2 gets copies, V1 answers | `shadow_started`, `shadow_mismatch_rate` |
| | `V2-canary` | V2 answers a share | `canary_started`, `canary_stage`, a clean shadow of `shadow_min_days` |
| | `V2-only` | V2 answers all, V1 idle | cutover date, start of the watch |
| | `V1-deleted` | finished | 14 idle days shown, the deletion PR |
| `failed` | | a check failed | the reason in `notes`; blocks the phase gate |
| `halted` | `Halted` | cannot go on | `halt_reason`, a file in `ai/migration/halts/` with cause and way out |
| `parked` | | set aside, can come back | `parked_reason`, `parked_blocker` (`decision-pending`, `third-party`, `arch-debt`, `adr-needed`, `other`), `parked_at`, `prior_status`, `prior_phase` |
| `deprecated` | | will never be ported; cannot be undone | an accepted `deprecation_adr`, `deprecation_reason`, `deprecated_at`, `tenant_impact`, `v1_sunset_date`; for dead code only `deprecation_reason: dead-v1-no-callers` and its evidence |
| `rolled-back` | | its phase was reverted | returns to the earlier status |

A new status is a change to this page and the validator, never a free edit.

## Other fields

`parity_test` (`missing`, then `passing` with its recorded run) · `phase_passed_at`, `ported_in_phase`, `ported_at` · `tier_history` · `reachability:` (the six axes) · `changes_baseline` (what an accepted difference changes; with its ADR in `intentional_break: ADR-NNN`) · `audit_provenance` · `perf_decisions` · `cross_repo_task` · `depends_on` · `composes` (V1 rows this one joins) and `composite_of` (rows it was split into) · `cutover_mechanism` (`feature-flag`, `strangler`, `dns-swap`, `blue-green`, `parallel-write`, `shadow-read`, `sticky-session`, `direct`) · `cutover_stage_targets` (`shadow_min_days: 7`, `canary_stages: [1, 10, 50, 100]`, `v1_idle_min_days: 14`) · `soft_parity_tolerance` (cosmetic axes only; never money or permission) · `unparked_at`, `unparked_reason`.

## Who writes

The scan creates rows and resets them to `unverified`, keeping notes by id. The command that did the work changes its row. Only `/migration-gate` sets `phase_passed_at` and turns `pending-review` into `done`. Park, unpark, deprecate, promote-tier and rollback each have a command, which also adds a line to `ai/migration/_history.md`. No other hand edits a status.

## When the ledger and the repo disagree

`/migration-status` reports: a row `V2-only` with V1 code still called; a shadow with no report for 7 days; a test, contract or audit path that is not there; two rows with one `v1_path`; a canary step older than 7 days; a mismatch rate that rises; a row past its time. The repo is right; the row is corrected, and a `done` it cannot prove goes back to `unverified`.

An owner is a person, not a team. A feature waits until what it depends on is `done`.
