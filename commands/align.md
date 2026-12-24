---
description: "Use when asked to apply a convention the project ALREADY has, across the project or several areas: 'align the app to the design system', 'convention drift across the auth pages', 'some files do X, some do Y', 'stop reinventing the shared wrapper', 'our buttons ignore the spacing tokens on the auth pages'. The test is the remedy, not the noun: a documented token, accessibility or naming rule, layer boundary or named helper is applied in place, and the wrapper stays as it is. Not when every table, form, header, tab, filter, button or validation must end up behind ONE shared implementation, even said as 'some pages use the shared PageHeader and some roll their own' (/unify-surfaces). Not API envelope, errors, endpoint naming or paging, nor finish that does not exist yet (/polish). Not speed or architecture (/optimize), nor one narrow area (/align-recheck)."
compatibility: Requires the align pack (/setup-project --include=align) and at least one declared convention - a lint rule at error, a line a person wrote in ai/conventions.md, an ADR, a glossary, tokens or a named wrapper. Any stack.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /align [<scope>]

Finds where code does not follow a rule the project has declared, then fixes it in place. `<scope>` is a path or words; none means the whole project, one module at a time.

```
/align the orders module
/align --from-audit ai/audits/<date>-align.md
/align --plan | --dry-run | --status
```

## Requires the align pack

First check that `.claude/skills/align-detect/SKILL.md` and `.claude/skills/find-and-align/SKILL.md` exist. If either is missing, print exactly:

```
align pack not installed — /setup-project --include=align
```

and stop. Never do it by eye instead: without the pack nothing proves that a rule was declared, or that a fix changed nothing else.

## How to run

1. **Audit.** Run `/align-scan` on the scope: it finds the declared rules, checks every class AL-01 to AL-34, refutes each hit, and writes `ai/audits/<date>-align.md`. With `--from-audit <report>`, use that report instead. Only rows of its `## What to do next` are fixed, and each is checked again at its line first.
2. **Order.** MUST, SHOULD, OPTIONAL; inside each, the widest group first. One old value gets one new value everywhere.
3. **Send away what is not align's**, as `routed`, with the audit id: security, speed, data, error handling, dead code, copies that differ, complexity, new wording, API shape, anything that does not exist yet. The report names each row's command. A wrapper that lacks something the raw call needs: `/unify-surfaces`. A name that leaves the program (an API field): `/refactor` and an ADR.
4. **Fix each row with skill `find-and-align`**, one commit per row; in parallel up to `--max-parallel=<N>` (5) when files do not overlap. Change only the matched expression. Tests and snapshots are read-only. Verbs come only from the 21 in `.claude/rules/align-discipline.md`. Read [`core-discipline.md`](../templates/governance/core-discipline.md) first.
5. **Prove each row by its class:**
   - **EQ**, exactly equal: the token has the same value in every theme, the wrapper's defaults give the same props, the text equals the catalog's. Proof: a zero difference in computed style or compiled CSS. No harness: mark `static EQ` and write the check to run.
   - **VC**, a change someone can see, however small. Proof: a visual difference **and** `approval: <name>@<iso>` from a person. Until then the row is `pending-approval`. **Never accept a visual change yourself.**
   - **FN**, adds a declared guard, such as `<Can>`. Proof: a test as the role that must not see it.
6. **Run `align-sweep-gate.py ladder`** (in that skill's `scripts/`) for each row and over the whole run: every removed line was a hit, one value became one value, new names exist, tests untouched, baselines only shrink. A failed row is reverted and `halted`; the rest go on.
7. **Finish.** Lint, types, scoped tests. Unless `--no-boot-check`, skill `smoke-verify` starts the app: a moved import or a removed copy can break start-up with every test green.

**Not fixed, and why:**
- Two ways exist and nobody declared one: reported for a person to choose. A rule only a tool wrote down waits as `pending-ratification`: ask once per rule, not per row.
- The rule names something that does not exist: that row halts. `/setup-project --refine` declares what the code has; what it lacks is built by the command for its kind ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 10), never here. This run never edits the rules it checks.
- The fix would change behaviour: skip the row and say so.

## Report

Not found and not looked at read the same, so say both.

```
## /align: <scope>   verdict before: <ALIGNED | ALIGNED-UNVERIFIED (n) | …>   <audit report>
Looked at: <n> files · N/A <n> (<why>) · not looked at <n> (<why>) · blocked <n>
Fixed: <path:line>  <AL-nn>  <EQ | FN | VC approved>  <old → new>  <commit>
Pending approval: <path:line>  <AL-nn>  <old → new>  <where the pictures are>
Pending ratification: <rule and its line>  <n> rows
Routed: <path:line>  <AL-nn>  → <command>
Halted: <path:line>  <AL-nn>  <why>
Tests: <n>/<n> (count unchanged)
boot-check: pass | skipped(<reason>)
Not validated: <what did not run>
Risks: <…>
Revert: git revert <first>..<last>
Next: <approve, confirm, or a ready command>
```

Every row has its own line, never a count.

## Flags and rare cases

The sheet is [`align-full.md`](../templates/snippets/align-full.md) (in `.claude/templates/snippets/`, else `~/.claude/templates/snippets/`). Open the one section named.

| The call | Read there |
|---|---|
| any run that fixes; `--strict` `--quiet` | *Files* |
| `--plan` (writes a handoff file, edits nothing, exits) | *Plan* |
| `--status` `--resume` `--reset <module>` `--refresh` `--re-audit` `--ignore-ledger` `--restart` `--surface-blockers` | *A run over several days* |

`--focus=<list>` takes class ids: `--focus=AL-05,AL-11`. `--exclude=<scope>` leaves areas out. `--dry-run` prints each row's class and fix, no edits. `--allow-dirty` accepts uncommitted work, and never commits it.
