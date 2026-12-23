---
name: extract-hotpaths
description: Use in /setup-project --refine Phase 2.11 to rank the endpoints, queries and jobs most likely to be hot, and for each note N+1 risk, index coverage, cache and one suggested change, with file:line, into `.claude/_refine-extract.md`. Ranks and describes; /perf-audit and /db-audit prove.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-hotpaths

## Who decides

This skill lists hot paths for the project blocks. It does not prove faults. With the database pack installed, take rows from `n-plus-one-scan`, `index-coverage-scan` and `query-shape-scan` and cite them; with the performance pack, from `caching-scan` and `request-path-scan`. Without the pack, your reading is written `Unconfirmed (owner pack <x> not installed)`.

## Mechanical halt

- Read the handler, and every function it calls down to the database, before you score it.
- An N+1 site is `<file:line — reason>`. A missing index only after reading the migrations. "No cache" only after searching for one.
- No "appears to", "several queries". Not checked: `<NOT-DETECTED: not checked>`.
- Never suggest a cache on something that writes without saying what clears it.
- Fewer than 5 can be ranked: `<NOT-DETECTED: hotpaths: <N> ranked below threshold>`.

## Where the output lands

`_refine-extract.md` § Hot paths. Then **`ai/patterns/parallel-io.md`** (always there; created if not), and, with their packs, `.claude/rules/database-principles.md` and the `query-optimizer` agent.

## Inputs

`top_n` (default 10); `include_jobs` (default true); `output_section` (default `## Hot paths`).

## Procedure

### Step 1: Rank
Score each route, resolver, consumer and job, and take the top `top_n`:

| Points | Sign |
|---|---|
| 30 | named in monitoring config |
| 20 | top quarter by commits to the file |
| 20 | used by many callers |
| 15 | top quarter by tests |
| 10 | list, find, summary, report, dashboard |
| 10 | touches 3 or more entities |
| 5 | a comment says slow, expensive, optimize, cache |

### Step 2: N+1 and waiting in line
A query inside a loop (or inside `map` with an await). A relation read in a loop with nothing loading it up front (check the framework's default first). Two awaits in a row where the second does not need the first.

`none`; `low` = 1 likely place; `med` = 2 or 3, or one in a deep loop; `high` = 4 or more, or a loop in a loop.

### Step 3: Indexes
List each query's filter, sort and group columns, and compare with the indexes in the model and the migrations. A foreign key's own index does not cover two columns. `yes`, `partial`, `no`.

### Step 4: Cache
Decorator, get-then-set, materialized view, HTTP header. `yes` or `no`.

### Step 5: One change for each

| Seen | Suggest |
|---|---|
| N+1 | load `<relations>` up front, at `<file>` |
| awaits in a row | run `<calls>` together |
| missing index | `<table>(<columns>)` |
| hot read, no cache | cache by `<key>` for `<time>`; say what clears it |
| reads more columns than it uses | select `<columns>` |
| outside call while the user waits | move it to a job |
| list with no paging | the project's own paging |
| nothing | "No uplift identified": say so, it is useful |

### Step 6: Append to `.claude/_refine-extract.md`

```yaml
extraction_date: <YYYY-MM-DD>
strong_signals: ["candidates-scored", "n+1-analyzed", "indexes-checked", "uplifts-identified"]
top_n: 10
hot_paths:
  - rank: 1
    name: GET <path>
    handler: <file:function:line>
    hotness_score: <N>
    score_breakdown: { monitored: <…>, git_churn: <…>, fan_in: <…>, coverage: <…> }
    n_plus_1_risk: <none|low|med|high>
    n_plus_1_sites:
      - <file:line — reason>
    index_coverage: <yes|partial|no>
    missing_indexes:
      - <Entity(columns): what exists today>
    cache_layer: <yes|no>
    uplift: <the change, with its file>
    estimated_savings: <queries or calls saved per request, and how you counted>
healthy_paths_count: <N>
```

## Quality gate

- **STRONG**: half of `top_n` or more score `med` or `high`, each with its site cited; or a third have a change with a counted saving.
- **WEAK**: fewer than 5 could be ranked. Write `[REFINE-WEAK: hotpaths]`.
- In between: not STRONG. Give the counts and say which paths look healthy.
