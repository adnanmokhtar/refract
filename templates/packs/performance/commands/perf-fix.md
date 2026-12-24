---
description: "Use when asked to fix or close the findings of a /perf-audit or /bundle-perf report, one id or all. Each is re-checked, reproduced by a test that fails first, fixed at its root and checked again, with its siblings. No speed-up is claimed without a before and after. Asks before it changes what a cache may return, the data model, infrastructure or a public contract."
kind: command
pack: performance
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /perf-fix [audit-report-path | finding-id ... | --all] [--plan]

A finding is closed when the test that proved it passes for every variant of its class and nothing else got worse.

## 1. What to fix
- Read the findings from the latest `ai/audits/<date>-perf.md`, the `/bundle-perf` report the user names (`ai/runtime/bundle-perf-<date>.md`), or an audit in this chat. A finding the user states with its place, class and evidence also counts.
- None of these: stop, and point to `/perf-audit`. Never make up a list.
- Order: BLOCKER, HIGH, MEDIUM, LOW. Within one, shared code (a client factory, the cache wrapper) before single call sites.
- Rows another installed pack closes: database rows to `/db-fix`; a cache key missing its tenant, user or role, or a private response in a shared cache, to `/security-fix`; mobile rows to the mobile pack. Not installed: close the cache row here with a two-tenant test; a schema change is a written proposal.

`--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)): sections 1 and 2 read-only, then `.claude/plans/perf-fix-<slug>-<YYYYMMDD-HHmm>.md` with, per finding, the test, its sizes, the fix, what else to measure and any stop it meets. An open choice goes under `## Known unknowns`. Print the path and end: no code, no test.

## 2. Stop and ask before
Asked as `askPolicy` says; the items in [`ask-policy.md`](../../../snippets/ask-policy.md) §6 are always asked. The rest of the list goes on meanwhile.
- **What a cache may return**: a new cache, expiry, staleness, clearing time, eviction, caching failures or a signed-in response. `@caching-architect` designs it. Not a stop: a missing identity part in a key, or a size cap on a cache that had none.
- **The data model**: schema, index, migration, stored data.
- **Infrastructure or how it deploys**: pool, worker, replica, timeout, queue or autoscale values in production; a new store or service; proxy, probe or CDN settings; moving a schedule, sessions, uploads or migrations. Show the arithmetic and the cutover: a session move logs everyone out, uploads need their old files moved.
- **A public contract**: a cap on a list, a changed shape, work turned into a job.
- **How parallel work behaves**: fail fast or settle all, order, at least once or at most once.
- **A new dependency**, after ruling out one the repo has.

A stop that is a choice (a cache, capacity, a store, a dependency) is put as a decision card ([`decide-before-change.md`](../../../snippets/decide-before-change.md) §8 to §10): the measured share of the cost, the in-code fix first, the bigger move, leaving it, and one recommendation. Card and pick live in `ai/dynamic/decisions-pending.md` by key; read it first, and build a pick already given.

## 3. For each finding
1. **Check it is real.** Read the file whole, its callers, and a sibling that does it right. Look for the guard, config or framework default that already covers it ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Refuted: say why, change nothing. Unconfirmed: run its probe first.
2. **Reproduce it.** Open `references/fixes.md` in the skill that raised it (`request-path-scan`, `memory-growth-scan`, `caching-scan`) for the class's test, its fix and what else to measure. Browser rows: the owning skill's fix. Drive the real entry point and mock only the far side. Cover the class's variants in [`proof-oracles.md`](../../../snippets/proof-oracles.md), the normal path as a control, and one size the fix was not written against. It must **fail on its own assertion**. No harness possible: record the probe's output word for word, or leave the finding unconfirmed. No fix before a failure.
3. **Fix the cause** in the project's own idiom, at the shared place when there is one.
4. **Check again.** The test and every variant pass, the control is unchanged, the suite is green, and what the fix could hurt is no worse: memory always, plus the row's list. Compare timings only from one harness, at least 10 runs a side, interleaved; a difference inside the noise is `NO-CHANGE`. Anything worse: rework or revert.
5. **Run the detector again** on the changed lines. It must be quiet there.
6. **Find the siblings.** Search the cause, not the symptom. `N_found == N_fixed + N_explained + N_followup`.
7. **Commit**, one per finding, `perf: <what cost what> (<finding id>)`, only where the repo allows it; otherwise leave it staged and say so. A shared unit that other code will use is declared in `.claude/_extracted-idioms.md` and `ai/declared-idioms.md` in the same commit (`decide-before-change.md` §10).

## 4. Never
- Move the cost: a cache over a per-row loop, `Promise.all` over the same N calls, a bigger pool, heap or timeout, a silenced lint rule.
- Fool the test: special-case its inputs, detect the harness, carry warm state across, patch the clock, shrink N, loosen or skip it.
- Do less to look fast: drop validation, permission checks, audit lines, fields or a fresh read.
- Tune what no profile or failing test points at.
- Write a speed-up nobody measured. It reads `SKIPPED [no-harness: <what is needed>]`.

## 5. When the claim is a cost
Measure before and after with the same harness, data, build and machine. The target comes from a profile (`/profile-perf`). It must meet the budget in `ai/runtime/perf-budgets.md` or the SLO, not only beat the old number; with no budget, propose one first. Profile again after each fix: the next hot spot is a new finding, not a silent edit.
Browser rows: bytes from the same build command are exact; Lighthouse is a median of 5; INP comes from field data only, else `SKIPPED [field-data-unavailable]`.

## 6. Report
Update the audit file (or a `-fix.md` beside it) and add one line to `ai/dynamic/changelog.md`. A decision still owed also goes in `ai/status.md`.

```
## /perf-fix: <n> closed · <n> staged · <n> waiting on a decision · <n> left
| Finding | Class | Test (file) | Result | What else was measured | Commit or state | Detector again | Siblings |
| P-03 | client per call | test/checkout.socket-count.spec.ts | fail → green | pool waits NO-CHANGE | <sha> | quiet | 3 = 2 + 1 + 0 |
| Metric | Budget | Before | After | Harness, runs | Verdict |
| POST <route> p95 | <n> ms | <n> ms | <n> ms | <tool>, 10 a side | PRODUCTION-GRADE, INCOMPLETE (<why>) or SKIPPED [no-harness: …] |
Status: PRODUCTION-GRADE | INCOMPLETE: <what is open>
```

- A row with no failing-first test, or a detector that is not quiet, is not closed.
- `PRODUCTION-GRADE`: every BLOCKER and HIGH closed or waiting on a named decision, every other applied row good or honestly `SKIPPED`, and `/perf-audit` (or `/bundle-perf`) on the touched files no worse.
- End with `## What to do next`: one numbered list of what is open, each with its fix, its check, or the decision owed ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). A class seen in two audits deserves a standing test or lint rule: name it.
