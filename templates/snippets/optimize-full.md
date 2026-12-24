---
purpose: What /optimize needs only sometimes, which is the files a fixing run writes and their checker, the plan handoff, a run over several days, and the record of a card from /task. The command's page names the one section to open.
---

# /optimize: the rare cases

Read the section the page named, and no other.

## Files

All under `ai/optimize/`. `~/.claude/scripts/validate-optimize-artifacts.sh` checks them; run it after Phase 0 and at the end, and mend what it reports. `--strict` and `--quiet` are passed to it: strict also wants the idioms file named in Phase 0 and a ledger even when nothing was fixed. `--phase-base=<sha before the first edit>` lets it check that code did not grow.

| File | Holds |
|---|---|
| `_architecture-decisions.md` | four blocks, none empty: **Dependency map**, **Responsibility map**, **Layer attribution**, **Detector run** (how many modules were read, never zero); then `### F-A-<n>` per finding with its `path:line`, and the order the moves land in |
| `_coverage-baseline` | coverage before the first edit, a number |
| `decisions.md` | the cards and picks, keyed `<change>:<target>` |
| `findings/<id>.md` | the finding and its proof. Performance and render waste: `baseline:` and `after:`, both measured |
| `ledger.md` | fenced YAML, one block per finding, keys at the line start: `id:` `class:` `status:` `gaps_in:` `gaps_closed:` `closure_verb:`. Needed whenever something was fixed; on a finished row the two counts are equal |
| `progress.md` | one block per area |
| `final-report.md` | the page's report. It must hold `Coverage:`, `boot-check:` (a skip is named again under `Not validated:`), and `## Actionable next steps` with a bash block. A speed claim with no measured pair is refused |

A hot path whose speed will be claimed is registered as a `performance` entry before the first edit (skills `profile-endpoint`, `lighthouse-ci`). An index proposed by `query-optimizer` or `database-optimizer` is applied here, with the query plan before and after. A primitive the project lacks, once picked, is built in the project's own shape with its ADR, and declared in the same commit in `_extracted-idioms.md` and `ai/declared-idioms.md` (kind `service`). A new dependency's card weighs upkeep, licence, size and supply chain, against the standard library.

Parallel work follows [`agent-fanout.md`](agent-fanout.md).

## Plan

`--plan` runs steps 1 to 6 of the page, edits no source, and writes `.claude/plans/optimize-<slug>-<YYYYMMDD-HHmm>.md` with the headers and Plan ID of [`plan-flag.md`](plan-flag.md). Print the path, the ID and one line, then exit. `--dry-run` writes no file at all.

- Both rounds of cards are shown at once, before writing. A pick becomes steps and is written to `ai/optimize/decisions.md`, the one other write, in one `chore(decision)` commit. No pick: a `## Known unknowns` row `Decide first:`, together with the small work in the modules it would move.
- The structure findings go in the plan, not in `_architecture-decisions.md`; the ledger does not move.
- Structure leads the steps. Constraints: behaviour kept, coverage kept, each speed claim measured before and after. The first step takes the capture of the page's step 7. Verification: lint, types, tests, G14, and G4 per speed step.

## A run over several days

`ai/optimize/progress.md` opens with a summary of counts, then one block per area:

```
### orders [done | in-progress | awaiting decision | blocked | pending | archived]
- Files walked: 28 · Findings closed: 24 / 27 · Decisions: 2 built, 1 left as is
- Commits: 24 · Diff: -344 lines · Speed: list 200ms → 35ms p95
```

A plain `/optimize` takes first an area whose pick has arrived, then the next pending one. A named scope skips ahead.

| Flag | Does |
|---|---|
| `--status` | prints progress, changes nothing |
| `--resume` | goes on with the area in progress, then areas whose pick is in |
| `--reset <area>` | does one area again |
| `--refresh` | looks for new and removed areas, adds them as pending or archived; keeps the rest; fixes nothing |
| `--re-audit` | ignores stored verdicts and looks at every area again; what is back is fixed in the same run |
| `--ignore-ledger` | the same, from nothing: backs up `ai/optimize/*` to `*-<iso>.bak.md`, keeps `decisions.md` and the ADRs |
| `--restart` | backs up the progress file and sets every area to pending; commits stay |
| `--surface-blockers` | prints every halted finding |

## From /task

- The card's record goes into `record=` as the run goes, by [`card-run-record.md`](card-run-record.md); `requirements-check.py` refuses the card without it. Tier `standard`, or `heavy` when a structure move or a migration on a filled table was picked; never trivial.
- `design.md`: the picked moves in order, what each keeps (the G14 entry or test), what is measured. `plan-critic`, when installed, reads it before the first edit.
- `review.md`: the reviewers' findings with their outcomes, each review saved by `persist-review.sh`. Who reviews: that sheet's one rule.
- `--resume=<run-id>` or `resume=1` adds to the record and never rewrites it.
- **Nobody to ask** (`--drain`, `drain=1`, `brief=approved`): build only what is already picked, in the store or the brief. Hold each new card, and the small work in the modules it would move; mark the area `awaiting decision`; end with `NEEDS_INPUT` and the cards.
