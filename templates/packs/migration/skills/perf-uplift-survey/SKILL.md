---
name: perf-uplift-survey
description: "Use when a ported feature's V2 code is written and its parity tests are green, to see what can be made faster while it is open: repeated queries, missing indexes, wide reads, slow outside calls, caching. Lists each with cost, saving and a decision."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# perf-uplift-survey

Writes `ai/migration/perf-decisions/<feature>.md`. Every idea ends applied, deferred or rejected, so nobody finds it again.

Run it after V2 exists and parity is green. It needs the contract's Performance characteristics, Side effects and Caller assumptions. Slowness outside a port: `/perf-audit`.

## Look for

Ask each of every loop, query and outside call in V1's path and V2's code. What a port breaks while making it faster:

| # | Look for | Do | Watch |
|---|---|---|---|
| 1 | a query or call in a loop | one batched read, chunks of about 500 | row order |
| 2 | a filter or sort with no index | `EXPLAIN` on production-sized data (`migration-rehearsal`), then an index added without locking | write cost; column order |
| 3 | every column read, three used | read those columns | a contract break unless Caller assumptions shows nobody reads the rest |
| 4 | the same lookup again and again | a request map; across requests the project's cache | a clearing rule; tenant and user in the key; never permissions, balances or prices on a timer alone |
| 5 | independent waits in series | bounded parallel: 8 or fewer for HTTP, never above the pool | hidden dependence |
| 6 | filter or sort in code | do it in the database | null and case order can differ |
| 7 | one write per row | batched, about 500 | per-row hooks and triggers may be skipped |
| 8 | model objects built to copy a few fields | plain rows, on reads | the model's casts and validation are skipped |
| 9 | a slow outside call in the request | a queue job | usually a contract break: someone relies on "200 means it was sent" |
| 10 | large responses | fewer fields, compression | callers' shape |

## Each candidate

- V1's line, V2's line, and a **measured** before and after: queries, p95, bytes, or a plan from `migration-rehearsal`. A guess is not a candidate.
- The caller or output line it does not touch.
- Decision: `applied`, `deferred` (with what it waits for) or `rejected` (why). The validator reads these words, and the numbers in applied rows.
- Applied: parity tests green before and after, one commit each.

```markdown
# Perf decisions: <feature>
> Contract: ai/migration/contracts/<feature>.md | Run by: <name> | Reviewed by: <name>
## Candidates
### 1. Customer read once per order: APPLIED
- V1 `<path:line>`, V2 `<path:line>`. Before: 15 queries, p95 75 ms. After: 1 query, p95 8 ms. Contract: order not promised (Outputs).
- Decision: applied. Parity: green before and after.
## Summary
- Applied n, deferred n, rejected n; measured p95, queries and bytes before → after; indexes and caches added.
```

## Stops

- No measurement, no line on both sides, or parity not run before and after an applied row.
- Order, nullability or timing of an effect changes: an ADR and a plan for the callers first.
- A second HTTP client, pool or cache when `ai/migration/_v2-anchors.md` names one: extend that one, in the layer the contract gives the effect to. New infrastructure is its own ADR and PR.
- A small saving inside a request ruled by one slow call: fix the slow call.
