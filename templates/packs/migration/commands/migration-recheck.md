---
description: "Check one area of V2 against V1 now and fix what differs, named in plain words (\"the sidebar\", \"the orders module\"), by path, or a whole phase. Needs no plan or ledger. Use to port or re-check one feature or screen; --re-detect-only reports without editing."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /migration-recheck <description or path …> | --phase=<N>

Finds the area in both codebases, reads both sources line by line, fixes V2, proves it, commits. No scan, plan, phase or ledger row is needed; a matching row is updated when there is one. No saved audit or summary is reused.

**Only while the port runs.** Under `v1_status: reference` the spec and today's V2 decide: revert nothing toward V1 unless the owner names the piece.

Needs both roots in `_v2-anchors.md`, `_extracted-idioms.md` or `codebase-profile.md`, green checks at HEAD, a clean tree. Read first: `.claude/rules/migration-discipline.md`, `ai/patterns/feature-port.md`.

## Flags

| Flag | Effect |
|---|---|
| `--phase=<N>` | every row of the phase, `done` ones too; needs plan and ledger; not with a description or path |
| `--re-detect-only` · `--dry-run` | report, no edit · show what would be checked |
| `--no-confirm` · `--always-confirm` | never ask which match · always show the match first |
| `--max-matches=<N>` (8) | more matches than this: ask to narrow; with nobody there take the first N and list the rest |
| `--match-on=v1\|v2\|both` | which path of a row must lie inside the given path (default both, either one is enough) |
| `--register-ledger` · `--ledger-only` | add a row when none matches · match rows only |
| `--v1-commit=<sha>` | V1 to read; default HEAD, pinned for the run |
| `--max-parallel=<N>` (4) · `--allow-dirty` | areas at once, one writer per file · go on with local changes |

## Steps

1. **Find the area.** Something with a `/` or a code extension is a path (globs and several paths work). Anything else is a description: read `codebase-profile.md`, the ledger, `ai/architecture.md`, `_extracted-idioms.md`, then the source, and work out which files it means here, as a colleague would, not by word search. Sure: print one line with the match and go on. Two real readings: ask. Nothing: say so, with `/migration-status`, `/migration-scan --since=<commit>` or a path as the next step.
2. **Compare the menus first.** For a module or a screen with tabs, list every place a user can go in V1 and in V2, in two layers: the routes, then tabs and panels inside each component (`parity-auditor` Section 0). The routes alone are not enough. A V1 leaf with no V2 leaf, or one buried as a section of another tab, is drift and is settled before anything else.
3. **Compare the source**, one [`parity-auditor`](../agents/parity-auditor.md) per area, on V1 at the pin and V2 now, axis by axis. Above eight areas run them in batches.
   Each difference is one row, `PARITY` or `DIVERGENT`. An ADR does not turn a row into a match: write `DIVERGENT (note: ADR-NNN keeps V2, confirm or revert?)`. When the user then says "do it like V1" with no exceptions, every `DIVERGENT` row goes back to V1, those with an ADR too.
4. **Fix and prove** as [`/find-and-fix`](find-and-fix.md) steps 2 to 4: V1 behaviour in V2's structure, `gaps_in` equal to `gaps_closed`, one commit per feature (`recheck/<id>: <what>`). A risky row goes to `/port-feature <id> --heavy`.
5. **Record.** Update the row if it exists. A `done` row that is still clean stays `done`; one with a new gap becomes `halted` until fixed. Nothing is rolled back. Halts go to `ai/migration/halts/<id>.md`, the audit to `ai/migration/audits/<feature>.md`, the run log to `ai/migration/runs/<timestamp>-recheck.log`, one line to `ai/migration/_history.md`: `<iso> recheck | paths=<…> | matched=<N> drifted=<D> fixed=<F> halted=<H>`.

One area's halt does not stop the others. Several with one cause are shown as one. Every matched area ends clean, fixed or halted.

## Output

```
Migration recheck: <area> → <features>
Clean <n> · drifted <n> · halted <n>
Fixed:   <id> (<name>): <gaps> closed, <path>
Halts:   <id>: <why> → <command>
Tests:   <result>      Diff: +<a> / -<b>

Not validated: <… | none, full suite ran>
Risks:         <… | none identified>
Revert:        git revert <first>..<last>
Next:          <command>
```
