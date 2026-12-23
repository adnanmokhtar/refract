---
description: "Use when one endpoint, page, job or flow is slow and the cause is unknown. Profiles it under a realistic load, names the main cause with its line and time, finds the same shape elsewhere, and ranks the fixes. Not for a whole-repo audit (/perf-audit)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /profile-perf <endpoint | page | job | flow> [--plan]

One slow thing, cause unknown. Measure first; a guess ("I think it is the database") is not an answer.

NOT: a whole audit → `/perf-audit`. One known query → `/optimize-query` (database). Page load → `/bundle-perf`; a mobile app → `/optimize-bundle` when the mobile pack is installed.

## 1. Know the target
The path; its budget (`ai/runtime/perf-budgets.md`, else ask or propose one); today's p50, p95 and p99 from a dashboard or a run; when it happens (cold cache, one tenant, large data, peak). "It got slow since…": compare with the last good state first (deploys, migrations, data volume, query plan).
Profile a local, CI or named non-production copy, with production-like data: ten rows hide an N+1. Production only when the user says so.

## 2. Profile
Run the `profile-endpoint` skill: warm up, a baseline and a load run, a profile, the query log. Split the wall time into CPU, database, cache, outbound calls, waiting, and garbage collection; then name the largest.
No shell or no way to run it: read the path end to end with the questions of `/perf-audit` §3, report what the code proves, and mark every cost `SKIPPED [no-harness: <what is needed>]`.

## 3. The cause and its siblings
- Name the line and its share of the time, from the profile. Skip a function that takes 1%.
- Search the same shape everywhere: the loader, the await in a loop, the per-call build. List each site. `N_found == N_fixed + N_explained + N_followup`; a count is a list of paths, never "probably the same elsewhere".
- Close each: `report-with-fix` · `report-flagged` (needs a schema, cross-service or design decision) · `dismiss` (inside budget; fewer than 3 sites and under 50 ms p95 together).
- Several candidates and no clear order: ask `@performance-optimizer` to rank by gain over risk.

`--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)): write the ranked fixes to `.claude/plans/` and stop.

## 4. Fix only when asked
One change at a time. The stops of `/perf-fix` §2 apply (cache meaning, schema, infrastructure, contract). Then profile again with the same harness. It is done when the budget is met, not when the number merely fell. Check what the fix could hurt: an index slows writes, parallel calls load the downstream, a cache takes memory and can be stale. Worse beyond the noise: rework or revert. The tests stay green.

## 5. Report
Save to `ai/runtime/profile-<subject>-<date>.md`.

```
## /profile-perf: <subject>: PRODUCTION-GRADE | INCOMPLETE (<what is open>) | PROFILE-ONLY
Harness: <tool, runs, data>   p95: <before> → <after> (budget <n> ms), or "<before>, no fix applied"
Time: CPU <n>% · database <n>% · outbound <n>% · cache <n>% · waiting <n>%
| # | Cause | path:line | Time now | After the fix | Effort | Same shape at |
Guardrails: <metric> <change> (noise ±<n>%)
```

A figure not yet measured is `PROJECTED`, and stays so until a new profile replaces it. `PROFILE-ONLY`: no fix was applied.
End with `## What to do next`: one numbered list, largest time saved first, each with its place, fix and the re-measure that proves it ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). Inside budget: one line saying so.
