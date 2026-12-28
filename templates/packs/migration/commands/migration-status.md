---
description: "Show where the V1 to V2 migration stands: counts per status, stalled and blocked rows, parked ones, waits on other repos, drift between ledger and code, next steps. Read-only; --json for tools."
kind: command
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# /migration-status [--json]

Never writes the ledger. Every number comes from a parsed row or a named file. No ledger: say no migration is in progress. A row that does not parse, or lacks a field its status needs (`ai/patterns/migration-ledger.md`): stop with the row and line.

**Read** the ledger; the newest `ai/migration/parity-runs/` report of each row in shadow or canary; audits; `halts/`; `parked/`; `perf-decisions/`; `cross-repo-tasks.md`; `git log` of the ledger (a shallow clone: leave the last-week part out and say so). A file the ledger names that is missing is drift.

**Report** to the screen, and to `ai/migration/status-<iso>.md` when asked:

1. Total and per status, with the share. What moved in the last 7 days.
2. **Stalled**: in progress over 30 days, `pending-review` over 7, shadow over 14, a canary stage over 7, `V2-only` over 30 with no deletion, parked over 90. Row, status, days, owner, last activity.
3. **Blocked**: row, what it waits for, that row's status and planned date.
4. **Waiting on another repo**: task, feature, owner, days open.
5. **Parked** and **deprecated**, always shown. Load per owner.
6. **Performance changes**: applied, deferred, rejected per kind; measured effect.
7. **Drift and risk**: code that contradicts the row (a V1 import of a `V2-only` feature), two rows with one `v1_path`, a mismatch rate or latency that climbs.
8. **Next**: the few actions that free most, each with its command.

`--json`: `generated_at`, `total`, `by_state{}`, `stalled[]{feature,state,days_in_state,sla,owner}`, `blocked[]{feature,blocked_by,blocker_state}`, `drift[]{feature,issue,severity}`, `perf_aggregate{applied_total,deferred_total,rejected_total,p95_delta_pct,queries_per_call_delta_pct,bytes_per_response_delta_pct}`.
