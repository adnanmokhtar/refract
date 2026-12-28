---
description: Show where a migration that spans several sibling repos stands, from each repo's own ledger, and which repo holds back which. Read-only.
kind: command
pack: workspace-baseline
allowed-tools: [Read, Grep, Glob, Bash]
---

# /migration-workspace-status [--repo=<name>] [--phase=<N>] [--show-deprecated]

What is wrong in the ledgers is `/migration-doctor`.

For each repo of `PROJECTS.md` read `ai/migration/ledger.md` and `ai/migration/_history.md`: rows by status, the current phase, blockers, the date of the last entry.
Then print:

```
Workspace migration status — <YYYY-MM-DD>

| Repo | Total | done | unverified | parked | deprecated | failed | Current phase |
|---|---|---|---|---|---|---|---|

Blocking across repos:
  <repo>/<row> (<status>) blocks <repo>/<row>: <what cannot start until it ships>
Phases: <repo> <n> of <m>, …   Drift: <which is ahead, and what that stops>
Stalled (no history entry in 14 days): <repo> phase <n>, last <date>
Next: <the one thing that unblocks most>
```

- Exact counts from parsed rows, each with its repo; no "about", no "most". Deprecated rows are hidden unless asked for, and their number is said.
- A frontend can be ported ahead of its API, but it cannot reach `V2-only` before the endpoints it calls are `done`: that is the drift to report. One phase of
  difference is normal.
- A repo that is missing, has no ledger, or a dependency that points to no row: say so, do not leave it out.
- **It never writes**, and reads only repos in `PROJECTS.md`.
