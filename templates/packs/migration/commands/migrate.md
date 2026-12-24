---
description: "Port V1 to V2 with one command, the whole project or one area: scan both, compare, port, prove, one commit per feature. No questions on the way except real blockers; ends with a short summary. Use when asked to migrate a module, page or everything."
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
disable-model-invocation: true
---

# /migrate [<scope>]

Reads both codebases, ports every live V1 feature V2 lacks or answers differently, and reports in one block. V1 decides behaviour, V2's structure decides shape, and the engineering baseline is the floor for guarantees. The user sees results, not phases, halts or ledger states.

**Only while the port runs.** Under `v1_status: reference` the spec and today's V2 decide: revert nothing toward V1 unless the owner names the piece.

`<scope>`: a description ("the orders module", "everything except admin") or a path; none means the whole project.

Read first: [`core-discipline.md`](~/.claude/templates/governance/core-discipline.md), `.claude/rules/migration-discipline.md`, `ai/patterns/feature-port.md`, `ai/patterns/migration-guardrails.md`.

## Needs

Both roots in `_v2-anchors.md`; `_extracted-idioms.md` or `codebase-profile.md` filled; lint, types, build and tests green; a clean tree (or `--allow-dirty`). Otherwise stop with one line saying what to fix.

## Steps

1. **Inventory.** One [`paired-inventory`](../skills/paired-inventory/SKILL.md) run for the scope, V1 from a `git archive` of the ledger pin, or `--v1-inventory=ai/migration/v1-inventory` with no V1 tree. Keep its folder as `$PI_RUN`; every check below receives it. A `blocked` lane goes to `Not validated:`. List features down to tabs, sub-tabs, dialogs and row menus. Drop dead V1 code only after the six-axis check (`migration-guardrails.md` halt 11) and name it.
2. **Order.** Foundation first (sign-in, tenant, shared parts), then by dependency. Risky rows run alone, through `/port-feature <id> --heavy`.
   A row starts trivial and rises to standard when a lane shows V1-ONLY or CHANGED keys, or V2 has under 70 % of any counted element V1 has five or more of (fields, buttons, handlers, guards, routes, queries).
3. **Port**, one agent per feature, `--max-parallel` at a time: the loop of [`/find-and-fix`](find-and-fix.md), steps 0 to 5, then the row check below, then one commit. In-place port (V1 and V2 in one checkout): the testing pack's `characterize` runs on the feature's paths before the first edit; without that pack write `Behaviour: not characterized (testing pack absent)` under `Not validated:`.
4. **Decide without asking:** V1 wins on wording, order, fields, permissions and navigation (a page turned into a tab is drift). A V2-only extra goes, unless an accepted ADR keeps it. A guarantee V2 dropped comes back. A guarantee V1 itself lacks is reported, never decided here.
5. **Start V2** after the last commit with the `smoke-verify` skill. Green tests over an app that does not start is a failed run. `--no-boot-check` only for a pure library. Record `boot-check: pass` or `boot-check: skipped(<reason>)`.
6. **Last check:** `~/.claude/scripts/validate-migration-artifacts.sh --all --pair-inventory="$PI_RUN"`.

**Row check, before a row may be `done`:**
- `~/.claude/scripts/validate-migration-artifacts.sh --feature=<feature> --pair-inventory="$PI_RUN"` exits 0. Otherwise the row stays `halted` with the failing check's name.
- [`parity-proof-scan`](../skills/parity-proof-scan/SKILL.md) on the row's diff: an edited V1-pinned test, a new skip, a re-recorded golden or a coverage drop over 5 points fails it. A suite that needs V1 and did not run here is `NOT-RUN`: the row keeps `parity_test: not-run` and the suite is named under `Not validated:`, never counted as passing.
- `gaps_in` equals `gaps_closed`.

Blockers that stop one feature, not the run: another repo must change, V1's source cannot be read, or closing the gap opens a security hole. Each is one line with its next command.

## Flags

| Flag | Effect |
|---|---|
| `--plan` · `--from-plan <file>` | write the plan and stop ([`plan-flag.md`](../../../snippets/plan-flag.md)) · port that plan |
| `--dry-run` | print what would be ported |
| `--max-parallel=<N>` | default 6 trivial, 3 standard, 1 heavy |
| `--exclude=<areas>` · `--include-dead` · `--allow-dirty` · `--no-boot-check` | as named |
| `--surface-blockers` | show every halted row |
| `--re-detect-fields` | put a field-by-field table of every bound input, V1 and V2, in the audit; use for form-heavy areas |
| `--status` | rebuild the progress file and report; no work |
| `--resume` · `--reset <area>` | go on with the open area · mark one area pending |
| `--refresh` | rescan and merge: new V1 features `pending`, gone ones `archived`, newly dead ones `deprecated`, the rest untouched; no port, ledger untouched |
| `--restart` | back up and rebuild the progress file, all areas pending; ledger and commits untouched |
| `--re-audit` | ignore saved verdicts and run the loop on every row; `--include-superseded` adds superseded and deprecated rows |
| `--ignore-ledger` | back up ledger, final report and progress as `*-<iso>.bak.md`, find features again from V1 at HEAD, re-tier, re-audit all, write new files. Accepted ADRs and the dead-code check still hold |

`--restart` does not repair stale ledger rows; `--re-audit` or `--ignore-ledger` does.

## Progress over several days

The ledger `ai/migration/ledger.md` is the truth. `ai/migrate/progress.md` is rebuilt from it on every run, never edited by hand; when they differ the ledger wins. Each run takes the open area, else the first pending one. A run pauses after 60 minutes (30 for a scope) and says so.

```markdown
# Migration progress  (projection of ai/migration/ledger.md)
Started: <date>
V1 root: <v1-project-root>/
V2 root: src/

## Summary
- Total areas: 22 · Done: 5 · In progress: 1 · Pending: 14 · Blocked: 2

## Areas
### orders [in-progress]
- Files walked: 12 of 18 · Findings closed: 9 / 11 · Commits: 9
- Paused at: <file> · Reason: <one line>
```

Area states: `done`, `in-progress`, `pending`, `blocked`, `archived`.

## Output

One block, nothing else:

```
Migration complete | paused | blocked

Scope:           <scope>
Features ported: <N>  <paths>
Commits:         <N>, one per feature      Diff: +<a> / -<b>
Tests:           <passed>/<total>          boot-check: <pass | skipped(reason)>
Skipped:         <N> dead V1 features, by id and name
Blockers (<N>):  <id> (<name>): <why> → <command>
Parity:          <N> rows proven with V1 present · <M> not-run
Not validated:   <each NOT-RUN suite with the variable it needs; each blocked lane; other checks not run | none, full suite ran>
Risks:           <what a person should look at | none identified>
Revert:          git revert <first>..<last>   (one commit per feature)

Next: <command>
```

`ai/migration/final-report.md`, when written, ends with `## Actionable next steps` ([`actionable-next-steps.md`](../../../snippets/actionable-next-steps.md)): one ready command per open row. Halted: `/find-and-fix <id>` or `/port-feature <id> --heavy`. Parked: `/migration-unpark <id>`. Another repo: `/cross-repo-task <id>`. Needs a decision: `/add-adr <feature>-v2-break`.
