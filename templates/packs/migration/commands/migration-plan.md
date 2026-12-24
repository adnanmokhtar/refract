---
description: "Group the scanned V1 features into phases by dependency and domain and write ai/migration/plan.md. Run after /migration-scan. Flags risky rows as heavy, names the checks every row gets, and gives each phase measurable exit criteria."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /migration-plan [--phases=<N>] [--max-features-per-phase=<N>] [--max-parallel=<N>]

Turns the ledger into `ai/migration/plan.md`. It adds no feature: every row traces to a ledger `id` with the same `v1_path`; a `v2_path` is a real file or a module `ai/architecture.md` declares. A V1 feature missing from the ledger halts this command: run `/migration-scan`.

Needs `ai/migration/scan-report.md` and a ledger with `unverified` rows. Reads also `ai/architecture.md`, `_extracted-idioms.md`, ADRs, `ai/patterns/v1-patterns-crossref.md` when present.

## Steps

1. **Read each feature** once in V1 (what it does, what it calls) and its V2 file if any. Above about 60 files split them among at most `--max-parallel` readers (default 4).
2. **Group.** Phase 1 is the foundation: sign-in, tenant, and the shared parts every later audit relies on (error envelope, tenant context, cache, audit and soft-delete base, concurrency, locale); its goal line names them, because the validator looks for them. Then by domain, a feature after what it depends on, API with its page and its job together. At most 12 features a phase (`--max-features-per-phase`). A feature is whole in one phase.
3. **Leave out** rows with `status: deprecated`; list them under "Dead, not ported".
4. **Flag heavy** every row that touches sign-in or permission, payments or cards, orders, carts, subscriptions, wallets, scheduled writes, server-to-server credentials, security parts, or data of many tenants (`migration-guardrails.md` § Tiers). A flagged row may not close as trivial.
5. **Write the plan**, set `phase: <N>` on each ledger row, add one line to `ai/index.md`.
6. **Check:** `~/.claude/scripts/validate-migration-artifacts.sh --all --quiet` (`check_plan_completeness`), and by eye: no row without a phase, no phase that needs a later one, every heavy trigger in the rollup, every cited ADR exists. A failure halts.

A dependency circle in V1, or a V2 architecture that must change first, goes to the user with a proposed ADR before any port.

## The plan file

Headings in quotes are read by the validator; keep them exactly.

```markdown
# Migration plan: V1 → V2
Generated: <date> · Scan: ai/migration/scan-report.md (<commit>) · Ledger: ai/migration/ledger.md

## V2 structure summary
Routing · module layout · data layer · auth · naming: one line each, with the file that shows it

## Cross-cutting audit dimensions
Every row is audited for these as well (keep those the project has):
- Tenant isolation: each query, cache key, job and async hop carries the tenant
- Cache keys, TTL and invalidation as V1
- Translations: every V1 locale, for every translated entity
- Naming at the HTTP boundary (snake_case, camelCase) does not leak inward
- Audit and soft-delete columns kept, on the project's base class
- Concurrency limit as V1; sequential to parallel only as a recorded change
- Error envelope: exception to status, code and message as V1
- <stack items: focus and contrast; idempotency keys, rate-limit headers, OpenAPI>

## Heavy-tier promoter rollup
| Row | Heavy trigger | Reason |
|---|---|---|

## Phase 1 — Foundation
**Goal**: <one line>
### Features in this phase
| ID | Feature | V1 path | V2 path | Shape | Effort |
|---|---|---|---|---|---|
### Phase exit criteria
- every feature `status: done`, `parity_test: passing`; an ADR for each intended change

## Phase 2 — <domain>
(same shape, one per phase)

## Phase K — Cleanup and V1 retirement
Flip routes, V1 read-only, V1 traffic 0 % for 14 days, archive V1; exit: `/migration-final` passed

## Dead, not ported
## Total features: <N> across <K> phases

## Actionable next steps
<one ready command per gap and per heavy row: /migration-phase <N> --audit-only, /migration-promote-tier, /migration-park>
```

`/migration-fast` refuses `--audit-only`; use `/migration-phase` for it. Contract of the last section: [`actionable-next-steps.md`](../../../snippets/actionable-next-steps.md).

## Output

`ai/migration/plan.md`: phases, features, foundation size, largest phase. Next: `/migration-phase 1`.
