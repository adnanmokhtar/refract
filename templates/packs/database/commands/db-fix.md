---
description: "Use when asked to fix or close the findings of a /db-audit report, or one database fault already confirmed. One at a time: prove it with a failing test, fix the cause in the project's own way, run the detector again, sweep for siblings. Asks before a migration on a full table, a drop, a backfill or anything that cannot be undone. Not for finding faults (/db-audit)."
kind: command
pack: database
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /db-fix [audit-report-path | finding-id ... | --all]

**A finding is closed when the test that proved it passes, for every variant of its class.** Rests on [`fix-bug-core.md`](../../../snippets/fix-bug-core.md) and [`proof-oracles.md`](../../../snippets/proof-oracles.md).

## 1. What to fix

Take the `## What to do next` list of the newest `ai/audits/<date>-db.md`, the ids given, or one fault whose place, class and evidence the person states (repeat it back). **None of these: halt and send them to `/db-audit`.** Never make up a list.

Wrong ask? One slow query → `/optimize-query`. A new column or index → `/add-migration`. Cross-tenant leaks and races on money, stock or single-use values → `/security-fix` when the security pack is installed; otherwise fix them here, tagged `security-class (owner pack not installed)`.

Order: MUST FIX, SHOULD FIX, OPTIONAL. Inside a tier, shared code (base repository, pool, runner) before a single call site. For each, note its detector, oracle and primitive (§ 4).

## 2. Stop and ask before

- a migration on a table that holds data, or on one whose size is unknown
- any drop, rename, truncate, narrower type, or `ON DELETE` turned to cascade
- a backfill, removal of duplicates or orphans, or conversion of stored money
- anything that cannot be undone; an applied migration is never edited, a new one is written
- a cap or a changed shape on a public API
- an isolation level, a production pool or timeout value
- a copy table, materialised view, partitioning or a cache

`askPolicy` decides how ([`ask-policy.md`](../../../snippets/ask-policy.md); its § 6 items are asked under any policy). A real choice goes on a decision card ([`decide-before-change.md`](../../../snippets/decide-before-change.md)): the measured cost, then the cheapest fix first, the bigger one, and leaving it, which is not offered for a security, data-loss or correctness fault. Its key goes in `ai/dynamic/decisions-pending.md`. Park that finding and go on.

Never run a migration or backfill on a shared or production database.

## 3. The loop, one finding at a time

1. **Check it is still true** ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Refuted: record why, change nothing. Unconfirmed: settle it first.
2. **Write the test that fails**: through the real entry point, on the project's real engine (no mock, no SQLite in place of Postgres), with enough rows, covering the class's variants and one normal case that must not change. It fails on the assertion, not the setup. With no harness, record the probe's output. **No failing proof, no fix.**
3. **Fix the cause** the way a correct sibling does it, at the shared root when there is one. Schema changes go through `/add-migration`.
4. **Prove it**: the test and all variants pass; the normal case is the same; nothing new costs (an eager load that multiplies rows, an index that slows a hot write). A difference inside the noise is `NO-CHANGE`.
5. **Run the detector again** on that line and the diff. Still reported: the fault moved, reopen it. A new migration goes through `migration-safety` too.
6. **Sweep**: say the cause in one line, search for it everywhere, check each hit. `N_found == N_fixed + N_explained + N_followup`.
7. Tests, types, lint; for a migration, up, down, up on a scratch database. One commit per finding (`fix(db): <what broke> — <id>`) where the repo's rules allow; otherwise leave it staged and say so.

**Not a fix:** a cache around a loop, parallel copies of the same queries, a bigger pool, a longer timeout, an index with no plan, a slice in code, a silenced linter or edited detector.

## 4. Class, detector, proof, cure

| Class | Detector | Proof | Cure |
|---|---|---|---|
| Query, count or write per element | `n-plus-one-scan` | same statement count at 2 and 20 | eager load on the list query, one `IN` batch, a loader per request, one bulk write |
| Joins that multiply | `n-plus-one-scan` | rows out against parents | split or select-in load |
| No limit, deep offset, unstable order | `query-shape-scan` | seed past the cap; walk pages while writing | server cap, keyset with a unique last column, streaming for exports |
| Too much read, work in code, long `IN` | `query-shape-scan` | plan; rows read against used; a list past the limit | columns, filter and sum in SQL, `exists`, chunks |
| Predicate no index serves | `query-shape-scan` | plan | rewrite it; else an expression or trigram index |
| Missing or wrong index | `index-coverage-scan` | plan on seeded, analyzed data | worth-it verdict (`@query-optimizer`), then an online build |
| Extra or unused index | `index-coverage-scan` | 30 days of use on every node | propose the drop; always ask |
| Missing FK, unique, NOT NULL, CHECK | `schema-integrity-scan` | the bad write is refused, two at once for unique | clean the data, then the constraint, online |
| Money as float, time with no zone, narrow key | `schema-integrity-scan` | exact values in and out | exact or zoned type by expand and contract; always ask |
| Schema sync in production | `schema-integrity-scan` | config per environment; no drift | remove it; migrations only |
| Deleted rows shown; personal data kept | `schema-integrity-scan` | delete a row, every path hides it; aged rows leave | the global filter; a purge job (ask) |
| Entity and database differ | `schema-diff` | the difference is empty | the missing migration, or fix the entity |
| Blocking or breaking migration | `migration-safety` | lock measured by `migration-rehearsal`; linter quiet | rewrite the pending file; steps across releases |
| Network call inside a transaction | `transaction-scan` | make it fail: nothing was sent | after commit, or an outbox row |
| No transaction, or the wrong handle | `transaction-scan` | fail midway: nothing stays | one transaction, its handle passed to every statement |
| Lost update, broken rule across rows | `transaction-scan` | run it many times at once | atomic conditional update, version column, row lock, constraint |
| Lock order, retry, job claim, long or hot | `transaction-scan` | two sessions at once | sorted locks, bounded retry of the whole transaction, `SKIP LOCKED`, shorter work |
| Pool, pooler, timeouts, replica, leaks | `connection-config-scan` | a slow statement is cut; the arithmetic; injected lag; handle count | size from the server's limit, each timeout set, primary after a write, release in `finally` |

Naming drift goes to `/polish`. A costly statement from the live lane goes to `/optimize-query`; dead rows, wraparound and vacuum to `@database-optimizer`.

## 5. Output

Update the audit report, one line in `ai/dynamic/changelog.md`, and in `ai/status.md` each decision still owed.

```
## /db-fix: 2 closed · 1 staged · 1 escalated · 0 deferred
| Finding | Class | Proof test | Result | Guardrail | Commit / state | RE-DETECT |
| D-02 | query per element | test/orders/list.query-count.spec.ts | fail→green | rows same | <sha> | quiet |
| D-07 | FK with no index | probe, seeded copy | fail (proof) | - | awaiting decision (card) | - |
Escalated: D-07 <what is asked, the options, the recommendation>
Siblings: 4 found = 3 fixed + 1 explained + 0 follow-up
Re-audit: NO-GO → GO on the touched files
Status: COMPLETE | INCOMPLETE
```

A row with no proof, or whose detector is not quiet, is not closed. Run `/db-audit` again on the touched files. COMPLETE means every MUST FIX is closed or escalated and nothing got worse. End with `## What to do next` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)); then `/learn-from-task`, and for a class seen in two audits, a check in CI.
