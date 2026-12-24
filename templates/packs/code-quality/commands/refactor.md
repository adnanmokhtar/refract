---
description: Restructure one named target without changing behaviour, any stack, with the refactoring-sweep moves only. For shared code, libraries and repos with no stack pack. Not for subtraction only (/simplify) or a whole project (/optimize).
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /refactor [<scope>]

The steps, the closed list of moves, the default scope and the ledger are in Refract's [`commands/refactor.md`](../../../../commands/refactor.md) (installed as `~/.claude/commands/refactor.md`). **Read it first.** This page only adds what holds in every language.

## Three gates it adds

- **Siblings win.** Search for an existing helper or module before writing one. A new one needs **3 or more real callers today**, not 2 ([`refactorer.md`](../agents/refactorer.md) § Safe refactors).
- **No new public API.** A changed exported signature halts until the user accepts a breaking change, with an ADR and the callers moved.
- **New symbols are extractions.** One that holds code already in the scope is fine. One that brings in a new idea is `introduce-abstraction`, an architecture move, and halts ([`refactoring-sweep`](../skills/refactoring-sweep/SKILL.md) § Hard rules).

## How

1. Read [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md) and [`core-discipline.md`](../../../governance/core-discipline.md).
2. Pin branches no test covers with [`test-shield`](../skills/test-shield/SKILL.md) before the move.
3. Run [`refactoring-sweep`](../skills/refactoring-sweep/SKILL.md) with [`refactorer`](../agents/refactorer.md).
4. More than one sitting: keep one row per change in `ai/refactor/ledger.md` (id, class, status, closure verb, `gaps_in`, `gaps_closed`) and run `bash .claude/scripts/validate-refactor-artifacts.sh`, or the copy in `~/.claude/scripts/`, before a row is `verified`.
5. Start the app with [`smoke-verify`](../skills/smoke-verify/SKILL.md): moved modules break start-up while tests stay green.

`/simplify` may only reuse what exists; making a helper belongs here. A documented idiom applied to a file that drifted is `/align`.

## Under `/task`

With `card=` and `record=`, write the card's run record as you go ([`card-run-record.md`](../../../snippets/card-run-record.md)): `run.json` with the tier and the `dispatch`, `design.md` read by `plan-critic` before the first edit above trivial, `review.md` from the reviewers of its § 5, each stamped by `persist-review.sh`, exactly as the canonical command says. A run without that record is stopped by `/task` as a stale install.
