---
description: Use when asked to extract, rename, flatten, split or move one named file, module or symbol without changing what it does, or when /align or /optimize sends a row here. With no target, works on the current git changes. Not 'refactor' used loosely for a whole-project clean-up, nor a structure move, speed work or a dead-code or duplicate sweep - those are /optimize.
compatibility: Any stack. Needs passing checks before it starts, so that "nothing changed" can be shown. A clean tree is best; --allow-dirty goes on without one.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /refactor [<scope>]

Changes structure, never behaviour: one known target, one known kind of move.

```
/refactor src/orders/service.ts
/refactor the checkout composable --dry-run
/refactor --plan | --status | --resume
```

**Scope.** A path, module, symbol or words. None: the files in `git diff --name-only HEAD`, staged ones too. Nothing changed either: stop and ask for a target; a whole project is `/optimize`.

## The ten moves

| Move | When |
|---|---|
| `extract-method` | one function does several things |
| `extract-class` | one class has two reasons to change |
| `extract-param-object` | five arguments, or three that always travel together |
| `flatten-conditional` | three levels deep: early returns |
| `move-to-module` | it sits in the wrong module of the same layer |
| `replace-magic-with-constant` | a bare number or string with a meaning |
| `replace-temp-with-query` | a variable that only holds a calculation |
| `replace-loop-with-pipeline` | a hand-written loop that maps, filters or sums |
| `rename` | the name does not say what it is |
| `encapsulate` | outsiders change its inside |

Anything else (splitting a module, crossing layers, speed, dead code, a value object, a polymorphic hierarchy) is not done here: name `/optimize`, or `/align` for a declared convention. The ten need no decision card, because the person chose the target.

## How to run

1. **Read** the target whole, every caller, and two siblings in the same module: their layout, names, wiring, errors and tests are the pattern. Read [`core-discipline.md`](../templates/governance/core-discipline.md) and the stack's own page, `.claude/commands/refactor.md`, when there is one. Checks are red: stop and say so.
2. **List the moves**, in order, each with its `path:line`. Skip a move that makes nothing simpler. A bug you meet is reported, not fixed here.
3. **Record today's behaviour before the first edit.** Skill `characterize` (testing pack) on the files, or an entry in `.claude/baselines/main/manifest.json` that covers them; then `bash .claude/scripts/baseline-capture.sh capture --paths=<files>`. Not installed: go on with the project's tests, and report `Behaviour: not characterized (<reason>)`, never "preserved".
4. **Make one move, with skill `refactoring-sweep`** where installed. `rename`: by symbol, then search every use, strings, config and tests included. Then lint, types and scoped tests. One commit per move. Coverage does not fall.
5. **Something new was extracted?** It needs three uses, or a sibling that does the same; the `refactorer` agent checks this and applies nothing. In the same commit declare it: an entry in `.claude/_extracted-idioms.md`, where it exists, ending `[declared: ai/declared-idioms.md]`, and its row in `ai/declared-idioms.md` (kind `wrapper`, `composable` or `service`), or the next setup drops it.
6. **Prove it.** `python3 .claude/scripts/behavior-diff.py --gate=G14 --base=<sha before the first edit>` must pass. A difference means this was not a refactor: stop, and undo it or take it to `/fix-bug` or `/add-feature`. Never re-record a baseline to turn it green.

**Stop and ask** when a public API would break: that is its own pull request, with an ADR.

## Report

```
## /refactor: <scope>
<path:line>  <move>  <what is simpler now>  <commit>
Left: <path:line>  <why>  → <command>
Diff: +<n> / -<n>    Tests: <n>/<n>
Behaviour: G14 PASS (<n> entries) | not characterized (<reason>)
Revert: git revert <first>..<last>
```

Next: `/review-changes` before the merge.

## Files

- `ai/refactor/ledger.md`: fenced YAML per move: `id:` `class: refactoring` `status:` `gaps_in:` `gaps_closed:` (equal when done) `closure_verb:` (one of the ten). Notes in `ai/refactor/findings/<id>.md`, session notes in `ai/refactor/progress.md`.
- `ai/refactor/final-report.md`, after a run over several files, ends with `## Actionable next steps` and one ready command in a bash block for each thing left.
- Then run `~/.claude/scripts/validate-refactor-artifacts.sh` and mend what it reports. It takes `--strict`, `--quiet` or `-q`, `--phase-base=<git-ref>` (checks line growth), `--ledger=<path>` and `--findings-dir=<path>`.

## Flags

- `--dry-run`: print the moves, write nothing.
- `--plan`: do steps 1 and 2, edit nothing, and write `.claude/plans/refactor-<slug>-<YYYYMMDD-HHmm>.md` with the headers and Plan ID of [`plan-flag.md`](../templates/snippets/plan-flag.md): one step per move with its sibling, the files as outputs, "behaviour kept" and "only the ten moves" as constraints, step 3 as the first step, and lint, types, tests and G14 as verification. Print the path and ID, then exit.
- `--status`: print the ledger. `--resume`: go on with it. `--allow-dirty`: accept uncommitted work.
- Not taken: `--refresh` `--re-audit` `--ignore-ledger` `--restart` `--reset` `--max-parallel` `--exclude` `--surface-blockers`.

## From `/task`

With `card=` and `record=`, the record is written as the run goes, by [`card-run-record.md`](../templates/snippets/card-run-record.md), which also says who reviews. Tier `trivial` only for one `rename` or inline in one file, else `standard`: then `design.md` holds the moves, what each keeps and the test that pins it, and `plan-critic` reads it before the first edit, when installed. `refactorer` is not one of the reviewers. `--resume=<run-id>` or `resume=1` adds to the record, never rewrites it.
