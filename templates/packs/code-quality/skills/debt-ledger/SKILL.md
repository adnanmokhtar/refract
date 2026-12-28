---
name: debt-ledger
description: "Answers \"what technical debt do we have\" and \"is it growing\": keeps one ranked file of unowned TODOs, unexplained suppressions, calls to deprecated APIs and packages majors behind, each with reach, cost and owner, and compares it with the last run. Fixes nothing."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: debt-ledger

Writes `ai/debt-ledger.md`: each debt with a place, a reach, a cost, an owner and a first-seen date, and what is **new, still open and paid** since the last run. Debt is a shortcut someone took knowingly, in code that runs. Not here: code nothing reaches (`dead-code-scan`), advisories and licences (`@dependency-auditor`), structure nobody accepted as debt yet (`architectural-diagnosis`), a live bug (`/quality-fix`), generated or fixture code.

## Four sources

1. **Markers with no owner or no date** (`TODO`, `FIXME`, `HACK`, `XXX`): `bash <this skill's base directory>/scripts/debt-ledger.sh [root]`. One that carries both, as `(name, 2025-01)`, is compliant, unless the project's rules forbid markers or dates in comments. A vague one ("handle later") is debt either way.
2. **Suppressions with no reason**, from `suppression-scan`'s output for this commit, never a new search: groups 0b and 2a, one item per rule. One that hides a live error is a defect: cite it, do not rank it. No output: run that skill's script and mark the section `inventory only`.
3. **Calls to deprecated APIs:** the script's list of declarations, and the compiler's or linter's warnings for library ones; then their callers. Urgency is when the API goes away. Your own deprecated API mid-migration counts by the callers that are left.
4. **Packages one major or more behind the latest stable:** the package manager's `outdated`, with whether a codemod or guide exists. No network: `UNVERIFIED`.

## Rank

Reach (callers, modules, a hot path, an upgrade it blocks) against cost (a codemod, or a change by hand at each place). Wide and cheap first, wide and costly next with a date, narrow and costly last; older goes up. Age and owner from `git blame`, looking through a reformat with `git log -S`. Author gone or unclear: `NEEDS OWNER`.

**Match an item with the last ledger by kind, file and the text of the line, not the line number:** a moved line is still open, not paid and new again. Paid means the place was read and is clean. No last ledger: `baseline`, everything is new.

## The file

```markdown
# Technical debt ledger: <date>
> Commit <sha>. Previous: <date, sha | baseline>. New +<n>, paid -<n>, net <n>. Open: <n>.
> Not counted: <source: why>

## Change since last run
| | Count |
|---|---|
| Paid | <n> |
| New | <n> |
| Still open | <n> |

## Open debt (ranked)
### D-001: deprecated-api [P0 · reach high · cost low]
- Evidence: <path:line> calls `oldClient.fetch()`, removed in v6. 23 callers, 6 modules
- Owner: <name | NEEDS OWNER> · Since: <date> · Due: before the v6 upgrade
- Pays it: <codemod or steps>

## Paid since last run
- D-0xx: <path:line> <what was done>
```

Kinds: `undated-todo`, `suppression-no-justification`, `deprecated-api`, `dependency-major-lag`. Ids stay the same across runs. `/check-health` quotes the header only.

Before you finish ([`postcondition-check.md`](../../../../snippets/postcondition-check.md)): every place still exists; new plus still open equals the open total, and so does the last total plus new minus paid; every source is counted or under "Not counted". What you could not check is `NOT RUN` with the reason. Net debt rising run after run is your first line.
