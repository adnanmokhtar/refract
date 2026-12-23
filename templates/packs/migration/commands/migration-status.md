---
description: "Show where the V1 to V2 migration stands: counts per status, stalled and blocked rows, parked ones, waits on other repos, drift between ledger and code, next steps. Read-only; --json for tools."
kind: command
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# /migration-status [--json]

Reads and never writes the ledger. Every number comes from a parsed row or a named file; no "about", no guess. Nothing runs it on a schedule. No ledger: say no migration is in progress. A row that does not parse, or lacks a field its status needs (`ai/patterns/migration-ledger.md`): stop with the row and line.

## Read

The ledger; the newest `ai/migration/parity-runs/` report of each row in shadow or canary; audits; `halts/`; `parked/`; `perf-decisions/`; `cross-repo-tasks.md`; `git log` of the ledger (a shallow clone: leave the last-week part out and say so). A file the ledger names that is missing is drift.

## Report

To the screen, and to `ai/migration/status-<iso>.md` when asked:

1. **Total and per status**, with the share.
2. **Moved in the last 7 days.**
3. **Stalled**: in progress over 30 days, shadow over 14, a canary stage over 7, `V2-only` over 30 with no deletion, parked over 90. Row, status, days, owner, last activity.
4. **Blocked**: row, what it waits for, that row's status and planned date.
5. **Waiting on another repo**: task, feature, owner, days open.
6. **Parked** and **deprecated**, always shown.
7. **Load per owner.**
8. **Performance changes**: applied, deferred, rejected per kind; measured effect.
9. **Drift and risk**: code that contradicts the row (a V1 import of a `V2-only` feature), a mismatch rate or latency that climbs.
10. **Next**: the few actions that free most, each with its command.

`--json`: `generated_at`, `total`, `by_state{}`, `stalled[]{feature,state,days_in_state,sla,owner}`, `blocked[]{feature,blocked_by,blocker_state}`, `drift[]{feature,issue,severity}`, `perf_aggregate{applied_total,deferred_total,rejected_total,p95_delta_pct,queries_per_call_delta_pct,bytes_per_response_delta_pct}`.
