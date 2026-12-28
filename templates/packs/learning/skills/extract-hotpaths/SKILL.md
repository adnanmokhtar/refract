---
name: extract-hotpaths
description: "Ranks the endpoints, queries and jobs most likely to be hot and notes for each N+1 risk, index coverage, cache and one change worth making, with file:line. For /setup-project --refine Phase 2.11. It describes; /perf-audit and /db-audit prove."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-hotpaths

It lists hot paths for the project blocks and does not prove faults. With the database pack installed, take rows from `n-plus-one-scan`, `index-coverage-scan` and `query-shape-scan` and cite them; with the performance pack, from `caching-scan` and `request-path-scan`. Without the pack, your reading is written `Unconfirmed (owner pack <x> not installed)`.

It lands in `_refine-extract.md` § Hot paths, then in **`ai/patterns/parallel-io.md`** (created if absent) and, with their packs, `.claude/rules/database-principles.md` and the `query-optimizer` agent.

- Read the handler, and every function it calls down to the database, before you score it. Not checked: `<NOT-DETECTED: not checked>`.
- An N+1 site is `<file:line — reason>`; check the framework's default loading first. A missing index only after reading the migrations; a foreign key's own index does not cover two columns. "No cache" only after searching for one.
- Never suggest a cache on something that writes without saying what clears it.
- Fewer than 5 can be ranked: `<NOT-DETECTED: hotpaths: <N> ranked below threshold>`.

**Inputs:** `top_n` (default 10); `include_jobs` (default true); `output_section` (default `## Hot paths`).

**Rank** each route, resolver, consumer and job, and take the top `top_n`:

| Points | Sign |
|---|---|
| 30 | named in monitoring config |
| 20 | top quarter by commits to the file |
| 20 | used by many callers |
| 15 | top quarter by tests |
| 10 | list, find, summary, report, dashboard |
| 10 | touches 3 or more entities |
| 5 | a comment says slow, expensive, optimize, cache |

`n_plus_1_risk`: `none`; `low` = 1 likely place; `med` = 2 or 3, or one in a deep loop; `high` = 4 or more, or a loop in a loop. Note too two awaits in a row where the second does not need the first.

`uplift` is one change with its file: load `<relations>` up front, run `<calls>` together, index `<table>(<columns>)`, cache by `<key>` for `<time>`, select `<columns>`, move a call the user waits for to a job, the project's own paging. Nothing: "No uplift identified", which is useful too.

Append to `.claude/_refine-extract.md`:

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
