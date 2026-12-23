---
description: Use when asked to optimize, clean up or speed up code across a project or several areas - 'optimize the whole project', 'speed up the dashboard', 'clean up the auth flow', 'architectural cleanup of finished code'. Diagnoses the structure first, fixes what causes other findings, then code quality and measured performance; behaviour stays the same. Not one extract, rename or move on one file (/refactor), nor drift from a declared convention (/align), nor a security or scale review (/audit).
compatibility: Any stack. Needs passing checks and a clean tree (or --allow-dirty). A speed claim needs something runnable to measure.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /optimize [<scope>]

Makes finished code simpler and faster without changing what it does. `<scope>` is a path or words; none means the whole project, one area at a time.

```
/optimize the dashboard --focus=performance
/optimize --plan | --dry-run | --status
```

## How to run

**1. Scope.** Resolve it to files; leave out tests, fixtures, one-time scripts, generated code and `--exclude=<scope>`. Read `CLAUDE.md`, `.claude/_extracted-idioms.md` or `codebase-profile.md`, `ai/architecture.md`, and [`core-discipline.md`](../templates/governance/core-discipline.md). Checks are red: stop and say what is red. Read `ai/optimize/progress.md` and `ai/optimize/decisions.md` when they exist: a done area is skipped, a decided move is not asked again.

**2. Read freely, first.** Read the files whole and write down everything that makes them hard to change or slow, with `path:line`. A security hole or a wrong result you meet goes in the report for `/fix-bug`; it is never folded into a clean-up.

**3. Phase 0: the structure. Always, whatever `--focus` says.** Use the `architectural-diagnosis` skill, else ask by hand:
- Does a layer do another's work (a screen querying the database, a controller holding business rules)?
- Do modules import each other in a circle?
- Does everything pass through one module? Does one hold unrelated jobs? Does one hold only data?
- Is sign-in, logging, error handling or retrying copied in many places?
- Is one shape repeated in three places or more?
- Which functions are both complex and often changed (`git log`)? Only those are worth splitting.

Write `ai/optimize/_architecture-decisions.md`: sheet § *Files*.

**4. Then the smaller questions, for what you did not see.** `--focus=<list>` narrows only these.

| Class | Ask | Skill, where installed |
|---|---|---|
| clean code | too long, too deep, a bare number, a name that says nothing, a comment instead of a name | `refactoring-sweep` |
| duplicated logic | the same code twice, identical in meaning | `duplication-scan` |
| dead code | nobody imports, reaches or reads it (dynamic use checked) | `dead-code-scan` |
| over-abstraction | one caller, one implementation, an option every caller sets the same | `refactoring-sweep` |
| performance | a query per row, waits that could run together, outside calls on a hot path, a missing index, columns nobody reads, filtering in code | `n-plus-one-scan` `query-shape-scan` `request-path-scan` `caching-scan` `memory-growth-scan` |
| render waste (screens) | state too high, work in the render body, unstable list items, a list not virtualized, a store that wakes everyone | `render-correctness-scan`; mobile rule `render-discipline.md` |

A newer `ai/audits/<date>-quality.md` or `-perf.md` replaces its questions. Two copies that already differ, or one rule done two ways, are a business question, not `dedupe`. A slow algorithm goes to `/analyze-complexity`, when the algorithms pack is installed, else is reported.

**5. Refute.** Drop a note only when you can quote why it is right or never runs hot ([`refute-before-report.md`](../templates/snippets/refute-before-report.md)). "God module" needs two unrelated jobs cited. A speed finding needs a number, measured or worked out. A structure move is judged once more by `@verifier`, when installed, before it becomes a card.

**6. Decide.** Every structure move, and every new cache, dependency, capacity value, or index or rewrite on a filled table without a measured `WORTH IT`, becomes a card ([`decide-before-change.md`](../templates/snippets/decide-before-change.md)): the evidence, then leave it · the smallest move that closes it · the full move. Show them together, wait once, as the project's `askPolicy` says. Picks go to `ai/optimize/decisions.md`. Build only what was picked. A one-way or monthly-cost option is always asked. These are step 1.7 (structure, before the first edit) and step 6.5 (what the later scan found, after its wave).

**7. Record today's behaviour before the first edit.**
- Skill `test-shield`: a branch you will touch with no test gets one now, or the finding is `blocked`. Coverage today goes in `ai/optimize/_coverage-baseline`.
- Skill `characterize`, then `bash .claude/scripts/baseline-capture.sh capture --paths=<scope>`. Not installed: report `Behaviour: not characterized (<reason>)`, never "preserved".
- For each speed claim, measure now.

**8. Fix, one commit per finding.** Structure first, one at a time; then look again, because many small findings are gone; then the rest, in parallel up to `--max-parallel=<N>` (5) on separate files. Look again before each fix, and after it until the same question no longer finds it.
- Structure: `move-responsibility` `introduce-abstraction` (3 places or more) `fix-layering` `centralize-cross-cutting` `split-god-module` `decouple-cycle` `merge-anemic-module`
- Code: the ten of `/refactor`; `remove` `inline` `dedupe` `replace-with-shared`. Lines do not grow, or the commit says why.
- Speed: `parallelize` `batch` `cache-with-explicit-ttl` `add-index` `project-columns` `push-down-filter`, with a test
- Render: `scope-state-down` `move-to-lifecycle` `extract-const-subtree` `memoize` `virtualize-list` `scope-animation` `select-store-slice`

**9. Prove.** Lint, types and scoped tests after each fix; coverage does not fall. After the structure moves, and again at the end:
`python3 .claude/scripts/behavior-diff.py --gate=G14 --base=<sha before the first edit>` passes. A difference means the fix changed behaviour: undo that fix, never re-record the baseline. A speed gain is claimed only through `--gate=G4`, 10 runs or more a side; `TOO-NOISY` is "not validated", not a win. Last, skill `smoke-verify` starts the app, unless `--no-boot-check`.

**Stop and ask** when a fix would change behaviour, touches security beyond the mechanical, or needs several pull requests. The rest goes on.

## Report

Not found and not looked at read the same, so say both.

```
## /optimize: <scope>
Looked at: <n> files · N/A <n> (<why>) · not looked at <n> (<why>) · blocked <n>
Structure: <move>  <path:line>  <what it removed>
Fixed: <path:line>  <class>  <what>  <commit>
Left: <path:line>  <class>  <why>
Below the bar, no fault: <module>  <why>  <path:line>
Behaviour: G14 PASS (<n> entries) | not characterized (<reason>)
Speed: <path>  <before> → <after>  (G4, <n> runs a side)
Tests: <n>/<n>    Coverage: <before>% → <after>%
boot-check: pass | skipped(<reason>)
Not validated: <what did not run>
Risks: <…>
Revert: git revert <first>..<last>
## Actionable next steps
```

Every finding has its own line, never a count. Next steps: one ready command per thing left, in a bash block. Turning them into cards waits for the person's word: `/task add ai/optimize/final-report.md`. Save as `ai/optimize/final-report.md`.

## Flags and rare cases

The sheet is [`optimize-full.md`](../templates/snippets/optimize-full.md) (in `.claude/templates/snippets/`, else `~/.claude/templates/snippets/`). Open the one section named.

| The call | Read there |
|---|---|
| any run that fixes; `--strict` `--quiet` | *Files* |
| `--plan` (writes a handoff file, edits nothing, exits) | *Plan* |
| `--status` `--resume` `--reset <area>` `--refresh` `--re-audit` `--ignore-ledger` `--restart` `--surface-blockers`; an area on hold | *A run over several days* |
| `card=`, `record=`, `--drain` | *From /task*, with [`card-run-record.md`](../templates/snippets/card-run-record.md) |

`--dry-run` shows what would change. `--allow-dirty` accepts uncommitted work.
