---
description: Use when asked to review or check one migration, or a branch's migrations, before merge or deploy; will it lock the table, lose data, break the running release, can it be undone. Gives each statement's lock class on this engine and version, anchored findings with the corrected SQL, and BLOCK, REQUEST_CHANGES or APPROVE. Not for the whole database (/db-audit) or writing one (/add-migration).
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /migration-review [file|recent]

Judge the migration against production's tables, not the empty development ones. No argument or `recent`: every migration on this branch against `origin/main`. Report only.

## 1. Gather

- Each file whole; the engine and **exact version**; the runner and **how it wraps files** (config, not the file: a missing `BEGIN` proves nothing).
- Table sizes from a database, a dated note in `ai/`, or a sibling migration. Unknown: treat as full, and say so.
- Any lock timeout set by the runner, a wrapper or the role; whether code or migration ships first (`ai/runbooks/deployment.md`).
- `ai/patterns/migrations.md`, and [`precedents/data.md`](../../../snippets/precedents/data.md) § Migrations: settled cases, do not reopen them.

## 2. Detect

Open the `migration-safety` skill and run it on the files (`FILES="<path>"`, or `DIFF=1 BASE=origin/main`), with its linter for this runner. No shell: apply its nine classes by reading. A linter that exists and could not run prints `linter: blocked (<why>)`, and then APPROVE is `unreliable`.

Then read every statement no search matched, and give each its class (safe, safe-with-pattern, unsafe, unknown) from the skill's engine sheet. Say which row. A rewrite the engine does not do is as wrong a finding as one you missed:

- `ADD COLUMN … DEFAULT now()` rewrites nothing; a volatile default does (Postgres).
- An InnoDB secondary index builds with writes allowed.
- `CONCURRENTLY` inside the runner's transaction fails, and the linter does not see it.
- InnoDB's instant add fails on a compressed table, a FULLTEXT index, or the row-version cap: ask for `SHOW CREATE TABLE`.

## 3. Ask what no linter can

- **Does the running release survive it?** Search the code outside the migrations for each dropped, renamed or tightened column: raw SQL, jobs, other services, exports. The ORM may cache columns or drop a default.
- **Does the next release work before it runs?** One order is declared: before or after the app.
- **Do the later steps exist?** For expand and contract, find each follow-up file on the branch. A promise in prose is a REQUEST until the file lands.
- **Is the data right?** A backfill with no WHERE, a default that is wrong for old rows, a narrowing that cuts values, duplicates before a unique index.
- **Does `down` tell the truth?** It cannot restore dropped data.
- **Is each new access path indexed**, and each foreign key's column where a parent delete or a join needs it (InnoDB makes that index itself)?
- Two migrations locking the same table in one release?

For a change that also touches entities or queries, dispatch `schema-reviewer`: it owns that side and the D1 to D5 bar.

## 4. Severity is mechanical

| Tier | When | Verdict |
|---|---|---|
| BLOCKER | schema sync in production · an unsafe statement on a full table · a safe-with-pattern one written without its pattern · `CONCURRENTLY` inside a transaction · a drop or rename the running release still uses · data destroyed with no recovery point · an applied file edited | BLOCK |
| REQUEST | no lock timeout, whatever the class · empty `down` on a reversible step · unbatched update on a large table · schema and data in one file · a promised step missing · an access path with no index | REQUEST_CHANGES |
| NIT | type, naming or comment style | none |

Any BLOCKER: BLOCK. Else any REQUEST: REQUEST_CHANGES. Else APPROVE. Do not ask whether to block. Ask only when a size is unknown and changes the verdict, when a finding contradicts an accepted ADR, or when an irreversible step gives no reason ([`ask-policy.md`](../../../snippets/ask-policy.md)). No ADR excuses schema sync in production.

## 5. Refute

Each BLOCKER goes to someone who did not find it ([`refute-before-report.md`](../../../snippets/refute-before-report.md)); alone, take a second pass and tag it `self-verified`. Clears: a table created in this release, a timeout set on the role, a forward-only policy in writing. Drop any line with no `<file:line>`, table, class and size basis, and any "might lock" or "looks risky" ([`hand-wave-grep.md`](../../../snippets/hand-wave-grep.md)). A duration appears only if `migration-rehearsal` measured it.

## 6. Output

```
Migration: <file>   Engine: <engine version>   Runner: <name> (wraps: <config:line>)
Tables: orders ~4M rows (<source>)   Linter: squawk, 4 hits read | none for this lane | blocked (<why>)

:12  SET lock_timeout = '3s'               -
:14  ALTER COLUMN status SET NOT NULL      safe-with-pattern, pattern missing

Verdict: BLOCK (1 blocker, 1 request)
BLOCKER  <file>:14  orders  §3  full scan under an exclusive lock
  Fix: <the corrected SQL or the steps>
  Verify: <what proves it>
REQUEST  <file>:31  orders  §8  empty down. Fix: DROP COLUMN status

Verification: 4 candidates → 2 findings · 0 unconfirmed · 0 hardening · 2 refuted
Coverage: §1 checked (0) · §2 checked (0) · §3 checked (1 → 1) · … · §9 checked (0)
```

All nine classes are printed. Every BLOCKER carries its fix. Save a long review as `ai/audits/<YYYY-MM-DD>-migration-review-<n>.md`.

End with `## What to do next` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): MUST FIX (data loss, blocking locks, no way back), SHOULD FIX, OPTIONAL, each with its fix and check, then run this again. A clean run is one line: "Safe: clear to apply."
