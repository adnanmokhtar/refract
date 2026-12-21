---
description: Profile and optimize one query (SQL string or endpoint that owns it).
---
<!-- generated-from: templates/packs/database/commands/optimize-query.md
     Faithful seed copy of the database /optimize-query command (literal-copy fallback for
     /setup-project Phase 4.2-AUTHOR when extraction has no signal). Abridging this file used to
     drop the per-engine check paths and the sibling-boundary section, so a greenfield project
     received a command that could only run against one engine. It now carries the source
     verbatim and check 8b holds the two in lockstep (COPY-DRIFT). REGENERATE whenever the
     command changes — do not hand-edit; edit the command and re-copy. -->


# /optimize-query <endpoint|sql>

Profiles a target query, proposes index / rewrite / denormalization, and emits a migration if applicable.

## The Premise (read this first, internalize, do not deviate)

**The slow query is real. The pattern almost always repeats — index miss / N+1 / missing limit / ungated SELECT \*.**

99% of slow queries fall into 4 buckets: (1) missing index on a hot WHERE / ORDER BY / FK, (2) N+1 in the calling code (the SQL is fine, the loop isn't), (3) missing LIMIT on a paginated endpoint, (4) ungated `SELECT *` pulling TOAST columns or wide rows. The 1% novel cases are denormalization candidates that need an ADR. Default to scanning the 4 buckets first — do not invent exotic fixes.

**The agent's job is exactly this:**
1. Capture baseline `EXPLAIN ANALYZE` against prod-shaped data.
2. Identify dominant cost (seq scan / sort / hash join / function-on-indexed-column).
3. Map to one of the 4 patterns. Apply the canonical fix for that pattern.
4. Re-run EXPLAIN. Confirm the index is used, the N+1 collapsed, the LIMIT lands, the column list shrunk.

**The agent does NOT:** jump to denormalization/matview before scanning the 4 buckets; add an index that left-prefix-matches an existing one; propose caching as a primary fix; tune `SELECT *` plans (replace with column list first); skip prod-shaped EXPLAIN validation.

**The agent ONLY asks the user when** (the project's `askPolicy` decides which of these are asked, and when: [`ask-policy.md`](../../../snippets/ask-policy.md)): the fix is denormalization/matview (write-cost ADR), an existing index left-prefix-covers the proposal, or the query is rarely-called below SLO threshold. The denormalisation, matview and rarely-called cases are asked with a decision card ([`decide-before-change.md`](../../../snippets/decide-before-change.md)); a left-prefix conflict is re-derived first (the halt below). The card shows the measured plan cost, the options (leaving it, the rewrite or the extended index, the bigger move), cost against gain with the write cost counted, what it delays, and a recommendation; the card and the pick go to `ai/dynamic/decisions-pending.md`, and every store is read by key before a card is raised, so a decided query is not asked again. An index fix needs no card: the worth-it verdict below is its cost-benefit on measured inputs. A `NOT WORTH IT` verdict is the recommendation to leave it; an `UNJUSTIFIED` one is "measure first", naming the missing input.

## Closure-verb tiers (mandatory dispatch table)

| Severity | Closure | User prompt? |
|---|---|---|
| **P0** — denormalization required (write-cost increase) OR materialized view (refresh-policy decision) | `escalate` (with ADR draft) | YES — halt, surface tradeoff |
| **P1** — index miss (single or composite, no left-prefix conflict) **and the worth-it verdict clears** | `code-edit` (generate migration, do NOT apply) | NO — auto-generate |
| **P1** — index would fix the plan but the worth-it verdict says NOT WORTH IT or UNJUSTIFIED | `report-only` (state the verdict and the losing side; propose nothing) | NO — the finding is the verdict |
| **P1** — N+1 detected (calling code loops over SQL) | `code-edit` (rewrite call site to batch / join / `IN (...)`) | NO — auto-edit |
| **P2** — missing LIMIT, ungated `SELECT *`, function-on-indexed-column | `code-edit` (canonical rewrite) | NO — auto-edit |
| Existing index left-prefix-covers proposal OR query rarely-called | `escalate` | YES — surface tradeoff |

**Forbidden:** proposing a denormalization or matview without an ADR draft. Proposing a 2-col index when an existing 3-col covers it. Proposing caching as the primary fix. Skipping the EXPLAIN-on-prod-shape gate. **Proposing any index without the worth-it verdict below** — a faster query bought with a permanently slower write path is not automatically a win, and this command is where that trade is priced.

## Mechanical halt — similar-query-scan

**Before generating the fix, the agent MUST run the similar-query-scan:**

1. Pull the top-20 slow queries **with each one's share of total execution time** — Postgres `pg_stat_statements`, MySQL `performance_schema.events_statements_summary_by_digest` (the slow-query log only when `performance_schema` is off, and it carries no share).
2. Match the target query's shape (table set + WHERE column set + ORDER BY column) against those 20.
3. If ≥ 2 siblings share the shape, the fix MUST apply to all of them — emit a single composite index or a single rewrite that covers the family. Single-query fixes when 3 callers share the pattern is index proliferation.
4. If the proposed index left-prefix-matches an existing index on the same table → HALT. Re-derive: extend the existing index or pick a different shape.
5. The validator-equivalent check: `siblings_found = siblings_covered_by_fix`. If unequal → HALT, surface the uncovered siblings.

If similar-query-scan finds zero siblings → the query is novel; proceed with single-fix but note the absence in the report (so the next slow query in this family triggers re-derivation).

## Mechanical halt — the worth-it verdict (index fixes only)

An index proposal leaves this command only with a completed verdict from `ai/patterns/indexing-strategy.md` § "Is this index worth adding?". Its three inputs are all queryable here, and two of them the command has already collected:

1. **Read share** — this query's `total_exec_time` / `SUM_TIMER_WAIT` as a percentage of the database's total. Already in hand from the similar-query-scan's top-20 pull; report the number, not the rank.
2. **Recoverable fraction** — rows read vs rows returned in the step the index replaces, from the baseline `EXPLAIN`. Already captured in Phase 4.
3. **Write cost** — the write rate on the target table, whether the indexed column is touched by the update path (on Postgres this decides whether **every** index on the table now takes an entry per update — the HOT loss), and whether the index will fit in the buffer pool alongside the existing ones. This is the input the command must go and get; it is not in the EXPLAIN.

Emit the verdict block verbatim in the report. **`WORTH IT` → generate the migration. `NOT WORTH IT` → report the verdict and stop; the finding is that the index is the wrong fix. `UNJUSTIFIED` (an input could not be measured) → propose it explicitly as unjustified and name the missing input — never round it up to a win.** A migration generated with a blank in that block is an invalid artifact.

When the fix is a rewrite rather than an index, this gate does not apply — a rewrite has no ongoing write cost.

## Lightweight default

**Default closure is bucket-mapped fix generation, no chatter.** The agent does NOT pause to ask "should I add an index or rewrite?" — the dominant-cost classification + bucket mapping decides. Migration is generated but never auto-applied (routes through `/migration-review`).

```
Auto-applied (no prompt): bucket-mapped fix
  - bucket: index-miss (composite tenant_id, created_at DESC)
  - similar-query-scan: 3 siblings covered by same index
  - left-prefix check: no conflict with existing indexes
  - worth-it verdict: WORTH IT (read share <pct>%, recoverable <R>→<N> rows, write cost <writes>/<window>)
  - migration generated: migrations/<NNNN>-<slug>.sql (NOT applied)
  - EXPLAIN before/after: <p95-before> → <p95-after> on <where-measured>
Escalated to user: <K>
  - denormalization candidate (write-cost ADR needed)
  - existing index left-prefix-covers proposal (refix or extend)
```

## Phases applied

All 7. Phase 6 = before/after `EXPLAIN ANALYZE` on prod-shaped data.

## `--plan`

Accepts `--plan` (see [`templates/snippets/plan-flag.md`](../../../snippets/plan-flag.md)). With the flag set: run Phases 1-3 read-only (trace the SQL, capture the baseline `EXPLAIN`, run the similar-query-scan, classify the dominant cost), then emit the index / rewrite / migration it WOULD generate — the exact DDL or rewritten SQL, the bucket it maps to, the siblings it covers — as a plan artifact under `.claude/plans/`. **Write no migration file, and touch `ai/` only to record a decision card's pick in `ai/dynamic/decisions-pending.md`.** A normal run (no flag) generates the migration (still never auto-applied) as documented.

## Honesty clause

No number without the run behind it: do not report a before/after timing or "index used" claim without a real `EXPLAIN ANALYZE` against prod-shaped data (per `migration-rehearsal`'s "no number without a real timed run" discipline). A fix validated only on dev's empty table is reported as `unvalidated`, never with fabricated millisecond figures. Do not list a Phase-3 read the agent did not open.

## When to use / NOT to use
- USE: slow endpoint surfaced by `/perf-audit` or APM; N+1 detected in code review; pre-launch query review for high-traffic endpoints.
- NOT: rarely-called paths (admin one-offs, batch jobs without SLO).

## Phase 1 — Understand

### Intent gate

If description suggests a different intent, halt with redirect: "add / new" → `/add-endpoint` (if new endpoint) or `/add-migration` (if new schema). "fix / broken" → `/fix-bug` (if behaviour bug). "audit / review" → `/db-audit` or `/perf-audit`. Proceed only for optimizing an existing query.

### Standard inputs

- Parse `<endpoint|sql>` arg.
- For endpoint: trace controller → service → repo → final SQL via TypeORM/Prisma logging or `LOG=query` env.
- For raw SQL: use directly.
- Success: chosen fix is one of (index / rewrite / denormalize / matview), with EXPLAIN before/after numbers and a migration file (not applied).

## Phase 2 — Organize

- Sub-tasks: capture baseline, identify dominant cost, pick fix shape, generate migration, validate on shadow data.
- Pause for confirmation if fix is denormalization (writes get more expensive — needs ADR).

## Phase 3 — Retrieve

ALWAYS:
- `CLAUDE.md` + `.claude/codebase-profile.md` — engine + ORM + migration tool + folder (the canonical engine/ORM source for every Retrieve phase in this pack).
- `ai/patterns/indexing-strategy.md` — the worth-it verdict (mandatory for any index proposal) and composite-vs-covering shape.
- `ai/patterns/migrations.md` — concurrent index, expand-contract.

CONTEXT:
- Target table's row count + relevant existing indexes (`\d+ <table>` Postgres or `SHOW INDEX FROM <table>` MySQL).
- **The table's write rate** — Postgres `pg_stat_user_tables` (`n_tup_ins + n_tup_upd + n_tup_del`), MySQL `performance_schema.table_io_waits_summary_by_table` (`COUNT_INSERT + COUNT_UPDATE + COUNT_DELETE`) — input 3 of the worth-it verdict. Without it the verdict cannot close.
- The statements that UPDATE this table, to see whether they touch the column being indexed.
- Recent migrations for that table (someone may have just added what you're proposing).

## Phase 4 — Generate

Dispatch `query-optimizer` with SQL + table size + existing indexes.

Capture baseline:
```bash
psql -c "EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) <SQL>"
# MySQL: EXPLAIN FORMAT=JSON <SQL>
```

Agent identifies dominant cost (seq scan, sort, hash join, function-on-indexed-column) and proposes ONE of:
- Add index (single or composite) — prefer covering for hot reads.
- Rewrite (`OR` → `UNION ALL`, push down WHERE, add LIMIT).
- Denormalize (only with explicit ADR — increases write cost).
- Materialized view (read-mostly aggregations).

Generate migration file in project's migration folder (do NOT apply).

## Phase 5 — Update

- `ai/status.md` — Recent Changes entry with before/after numbers.
- `ai/dynamic/changelog.md` — one-line summary.
- `ai/decisions/` — ADR if denormalization or matview chosen.
- `ai/patterns/indexing-strategy.md` — append example if a new index shape recurs.

## Phase 6 — Validate

- Re-run EXPLAIN ANALYZE on a copy of prod-shaped data; report before/after.
- Confirm new index is used (`Index Scan using <name>`).
- For composite index: confirm left-prefix isn't already covered by an existing index.
- Migration reviewed via `/migration-review` before apply.

## Phase 7 — Improve

- If similar slow pattern (e.g. unindexed FK + ORDER BY) appears 3+ times, queue pattern to `ai/dynamic/learned-patterns.md`.
- If the slow query slipped past code review, queue checklist update to `ai/dynamic/feedback-learned.md`.

## Output

```
Query: SELECT * FROM orders WHERE tenant_id = $1 AND created_at > $2 ORDER BY created_at DESC LIMIT 50
Table: orders (~<rows> rows)   Engine: <engine> <version>

Before (captured, not recalled):
  <dominant plan node>  actual time=<measured>
  Filter: tenant_id = $1 AND created_at > $2
  Rows read <R> → rows returned <N>

Worth-it verdict (indexing-strategy.md):
  Read share:   <pct>% of total exec time over <calls> calls
  Recoverable:  <R> → <N> rows in <plan-node>
  Write cost:   <writes>/<window> on orders; indexed column touched by update path: <yes/no>
                HOT impact (PG): <disqualifies / no change>; index size vs pool: <bytes> / <pool>
  Verdict:      WORTH IT | NOT WORTH IT — <losing side> | UNJUSTIFIED — <missing input>

Proposed: composite index (tenant_id, created_at DESC)
  Migration file: <migration-path>  (generated, NOT applied)
  Build: <CONCURRENTLY | ALGORITHM=INPLACE, LOCK=NONE> with a lock timeout — see /add-migration

After (on <where-measured>):
  <plan node using the index>  actual time=<measured>

If the verdict is NOT WORTH IT, this block ends at the verdict: no migration, no "After".
```

## Failure modes

- `EXPLAIN ANALYZE` on prod runs the query for real (Postgres always; MySQL with `ANALYZE`) — use snapshot or staging.
- Building the index is a separate risk from choosing it — Postgres needs `CREATE INDEX CONCURRENTLY` outside a transaction; MySQL/InnoDB builds a secondary index in place with concurrent DML permitted, but the clause should still be explicit and the lock wait bounded. `/add-migration` owns this; do not re-derive it, and do not repeat the folklore that InnoDB index builds lock the table.
- Index proliferation hurts writes; don't add a 2-col index when an existing 3-col covers it (left-prefix match). And on Postgres, indexing a column the update path writes costs more than one index's maintenance — it disqualifies HOT updates, so every index on the table pays.
- `SELECT *` plans differ from explicit column lists — pick column lists before tuning.
- Functions on indexed column (`WHERE LOWER(email) = ...`) defeat the index — fix query OR add functional index.
- Caching as a "fix" hides root cause — only after the query itself is reasonable.

## Related

### Sibling commands in database pack
- `/add-migration` — sibling command in database pack
- `/db-audit` — sibling command in database pack
- `/migration-review` — sibling command in database pack

### Patterns
- `ai/patterns/indexing-strategy.md`
- `ai/patterns/migrations.md`
- `ai/patterns/sharding-partitioning.md`

### Rules
- `.claude/rules/database-principles.md`
