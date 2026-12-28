---
description: "Applies a convention the project ALREADY has (token, naming or layer rule, declared helper) in place wherever code drifted. All behind ONE shared implementation: /unify-surfaces. A finish that does not exist: /polish. One file: /align-recheck."
compatibility: Requires the align pack (/setup-project --include=align) and at least one declared convention - a lint rule at error, a line a person wrote in ai/conventions.md, an ADR, a glossary, tokens or a named wrapper. Any stack.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /align [<scope>]

Finds where code breaks a rule the project has declared, then fixes it in place. The test is the remedy, not the noun: the rule or helper exists, and the wrapper stays as it is. `<scope>` is a path or words; none means the whole project, one module at a time.

```
/align the orders module
/align --from-audit ai/audits/<date>-align.md
/align --plan | --dry-run | --status
```

## Requires the align pack

`.claude/skills/align-detect/SKILL.md` or `.claude/skills/find-and-align/SKILL.md` missing: print exactly this

```
align pack not installed — /setup-project --include=align
```

and stop. Never do it by eye: without the pack nothing proves a rule was declared, or that a fix changed nothing else.

## How to run

1. **Audit.** `/align-scan` on the scope writes `ai/audits/<date>-align.md` (classes AL-01 to AL-34, each hit refuted); with `--from-audit <report>`, that report instead. Only rows of its `## What to do next` are fixed, each checked again at its line first.
2. **Order.** MUST, SHOULD, OPTIONAL; inside each, the widest group first. One old value gets one new value everywhere.
3. **Send away what is not align's**, as `routed`, with the audit id: security, speed, data, error handling, dead code, copies that differ, complexity, new wording, API shape, anything that does not exist yet. A wrapper that lacks something the raw call needs: `/unify-surfaces`. A name that leaves the program (an API field): `/refactor` and an ADR.
4. **Fix each row with skill `find-and-align`**, one commit per row; in parallel up to `--max-parallel=<N>` (5) when files do not overlap. Change only the matched expression. Tests and snapshots are read-only. Verbs come only from the 21 in `.claude/rules/align-discipline.md`. Read [`core-discipline.md`](../templates/governance/core-discipline.md) first.
5. **Prove each row by its class:**
   - **EQ**, exactly equal: the token has the same value in every theme, the wrapper's defaults give the same props, the text equals the catalog's. Proof: a zero difference in computed style or compiled CSS. No harness: mark `static EQ` and write the check to run.
   - **VC**, a change someone can see, however small. Proof: a visual difference **and** `approval: <name>@<iso>` from a person. Until then the row is `pending-approval`. **Never accept a visual change yourself.**
   - **FN**, adds a declared guard, such as `<Can>`. Proof: a test as the role that must not see it.
6. **Run `align-sweep-gate.py ladder`** (in that skill's `scripts/`) for each row and over the whole run: every removed line was a hit, one value became one value, new names exist, tests untouched, baselines only shrink. A failed row is reverted and `halted`; the rest go on.
7. **Finish.** Lint, types, scoped tests. Unless `--no-boot-check`, skill `smoke-verify` starts the app: a moved import can break start-up with every test green.

**Not fixed, and why:**
- Two ways exist and nobody declared one: reported for a person to choose. A rule only a tool wrote down waits as `pending-ratification`: ask once per rule, not per row.
- The rule names something that does not exist: that row halts. `/setup-project --refine` declares what the code has; what it lacks is built by the command for its kind ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 10), never here. This run never edits the rules it checks.
- The fix would change behaviour: skip the row and say so.

## Report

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

Every row has its own line, never a count, and "not looked at" is said apart from "not found".

## Flags and rare cases

The sheet is [`align-full.md`](../templates/snippets/align-full.md) (in `.claude/templates/snippets/`, else `~/.claude/templates/snippets/`). Open the one section named.

| The call | Read there |
|---|---|
| any run that fixes; `--strict` `--quiet` | *Files* |
| `--plan` (writes a handoff file, edits nothing, exits) | *Plan* |
| `--status` `--resume` `--reset <module>` `--refresh` `--re-audit` `--ignore-ledger` `--restart` `--surface-blockers` | *A run over several days* |

`--focus=<list>` takes class ids: `--focus=AL-05,AL-11`. `--exclude=<scope>` leaves areas out. `--dry-run` prints each row's class and fix, no edits. `--allow-dirty` accepts uncommitted work, and never commits it.
