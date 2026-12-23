---
name: debt-ledger
description: "Use for \"what technical debt do we have\", \"is our debt growing\", a quarterly or per-release debt review, or before planning. Keeps one ranked file of debt (unowned TODOs, unjustified suppressions, calls to deprecated APIs, packages majors behind), each with its reach, cost and owner, and compares it with the last run."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: debt-ledger

Debt found again in every audit belongs to nobody. This skill writes `ai/debt-ledger.md`, where each item has a place, a reach, a cost, an owner and a first-seen date, and says what is **new, still open and paid** since the last run. It records and ranks. It fixes and deletes nothing.

Debt here means a shortcut someone took knowingly, in code that runs. Not here: code nothing reaches (`dead-code-scan`), advisories and licences (`@dependency-auditor`), structure nobody marked (`architectural-diagnosis`; it enters once someone accepts it), a live bug (`/quality-fix`).

## Four sources

```bash
bash <this skill's folder>/scripts/debt-ledger.sh [root]   # markers and deprecated declarations, with the usual exclusions
```

1. **Markers with no owner or no date:** `TODO`, `FIXME`, `HACK`, `XXX`. One that carries both, as `(name, 2025-01)`, is compliant, unless the project's rules forbid markers or dates in comments. A vague one ("handle later") is debt either way.
2. **Suppressions with no reason.** Read `suppression-scan`'s output for this commit, never a new search: group 0b (how many, production and test apart) and group 2a (rules silenced in production, by count). One item per rule. Justified ones are not debt. One that hides a live error is a defect: cite it, do not rank it. No run for this commit: run that skill's script and mark the section `inventory only`.
3. **Calls to deprecated APIs.** From the script's list of declarations, and the compiler's or linter's own warnings for library ones, find the callers. Reach is their count; urgency is when the API goes away. Your own deprecated API mid-migration counts by the callers that are left.
4. **Packages one major or more behind the latest stable:** the package manager's `outdated`. Record current, latest, how many majors, and whether a codemod or guide exists. No network: `UNVERIFIED`.

Generated, vendored and fixture code is excluded.

## Rank

- **Reach:** callers, modules, a hot path, an upgrade it blocks.
- **Cost:** low for a codemod, high for a change by hand at each place with a risk to behaviour.
- **Order:** wide and cheap first, wide and costly next (give it a date), narrow and costly last. Older goes up. No item without both values.
- **Age and owner:** `git blame` for when the line arrived and who knows it. A reformat is not the start: look through it with `git log -S`. The author gone, or unclear: `NEEDS OWNER`.

## Steps

1. Note the commit. Read the last ledger; none: `baseline`, everything is new.
2. Run the four sources and drop what is compliant.
3. Match each item with the last ledger by kind, file and the text of the line, **not the line number**: a moved line is still open, not paid and new again. Paid means the place was read and is clean.
4. Rank, assign, write the file.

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

## Check before you finish

([`postcondition-check.md`](../../../../snippets/postcondition-check.md)) Every item has a place that still exists. New plus still open equals the open total, and the last total plus new minus paid equals it too. Every source is counted or listed under "Not counted". The file was written. Say `NOT RUN` with the reason for any of these you could not check.

Net debt rising run after run is the message: put it in your first line.
