---
description: "Use when asked to align or re-check one area against the project's conventions (\"the sidebar\", \"the orders module\", a path): scans it fresh, fixes what the written conventions settle, and names the command for the rest. No plan or ledger needed."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-recheck <description-or-path> [<more>...]

One area, one run: find it, scan it now, fix it, report. It needs no scan, plan, phase or ledger; an existing ledger is only updated.

| Flag | Effect |
|---|---|
| `--re-detect-only`, `--dry-run` | report, no fix |
| `--class=<list>` | only those AL classes; an old name goes through `align-detect` § The legacy class map, and one an owner holds is refused with the owner's name |
| `--no-confirm` · `--always-confirm` | take the best match · always show what the words matched |
| `--max-matches=<N>` | default 5; above it ask to narrow before any edit. Nobody there (`askPolicy` `midRun: park`): take the first N in your order, list the rest |
| `--register-ledger` | add rows for what is found (default: no new rows) |
| `--ledger-only` | only rows already in the ledger whose `scope` or `evidence` is inside the area |
| `--max-parallel=<N>` | 5 trivial, 3 standard, 1 heavy; isolation as in `/align-fast` |
| `--allow-dirty` | go on over uncommitted changes; never stage them |

**Halt when** no declared convention covers the area (no T1 or T2 row in the oracle map), lint, types, build or tests are red at HEAD, or the tree is dirty without `--allow-dirty`. One finding you already know is quicker by hand; the whole repo is `/align-scan`.

## 1. Find the area

A path (it has `/` or a file extension, globs allowed) is used as written. Words are understood, not searched for as text: read `.claude/codebase-profile.md`, `_extracted-idioms.md`, `ai/architecture.md` and `ai/modules.md`, open files until you know what "the sidebar" is here. Several arguments are added together. Sure: say it in one line. Two readings: ask which. Nothing: say so, and offer a path.

## 2. Scan it

`align-detect --scope=<paths>` on the source as it is now: the four align detectors and every installed owner's. No old row is taken as an answer. Then as in `/align-scan` §§ 2 and 3: every question of every file, the quote found again, every candidate refuted (`refute-before-report.md` § 10). `@align-evidence-auditor` reads what is left; a row it rejects is not fixed.

## 3. Fix or name the owner

- **Align closes it:** `find-and-align`, one commit per finding, `recheck/<finding-id>: <description>`; `@align-idiom-auditor` before the edit and after. It is the same ladder and the same limits as in a phase. Heavy rows wait for a reviewer; a VC row waits for a person's `approval:`.
- **Another pack closes it:** one owner line and no edit. The routing is `find-and-align` Step 1. Owner pack absent: `(not installed)`.
- **The line is generated (T2g):** one line to ratify, no edit.
- **A halt** stops only its finding. The same cause on several is one line ("4 halted: the dialog wrapper has no such prop").

After the last commit run `consistency`, `scope`, `lock-paths`, `names` and `ratchet` over the run (`/align-phase` § 3). Without a ledger, write the rows to `$RUN/ledger.md` in the ledger's format and give the gate that file.

## 4. Record and print

Log: `ai/align/runs/<YYYY-MM-DD-HHMMSS>-recheck.log`. Halts: `ai/align/halts/<id>.md`. With a ledger: update matching rows, and add to `ai/align/_history.md` `<iso> recheck | paths=<paths> | matched=<N> drifted=<D> fixed=<F> halted=<H>`. A row whose file is gone is `archived-pre-existing`.

```
Align recheck: <paths>   oracle: T1 <n>, T2 <n>, T2g <n>
Candidates <N>: findings <F>, unconfirmed <U>, refuted <R>
Fixed
  <path:line>  AL-11  EQ  raw client → declared wrapper; defaults repeat its options  <sha>
Waiting
  <path:line>  AL-06  pending-approval      nearest token changes 1px; images <path>
  <doc:line>   -      pending-ratification  generated line, <n> sites: confirm it
Owner lines (no edit)
  <path:line>  security  query built from input → /security-fix
Halted
  <path:line>  AL-11  the wrapper lacks <prop> → /unify-surfaces
Sweep: consistency <r> · scope <r> · lock-paths <r> · names <r> · ratchet <r>   tests <base> → <head>   lines <net>
Next: <one command per open line>
```

Every line opens with its full `path:line`. A second run on the same area drains what was waiting. A class that keeps coming back here needs a rule at error (AL-03).
