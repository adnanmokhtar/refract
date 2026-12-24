---
purpose: What /align needs only sometimes, which is the files a fixing run writes and their checker, the plan handoff, and a run over several days. The command's page names the one section to open.
---

# /align: the rare cases

Read the section the page named, and no other. The rules of the pack itself are in `align-discipline.md` and its own sheet, `align-discipline-full.md`.

## Files

All under `ai/align/`. **`ledger.md` is the only truth.** `progress.md` is a view written from it and never by hand: a module is `done` there only when all its ledger rows are finished (`verified`, `archived-*`, `parked`). Where they disagree, the ledger is right and the view is written again.

`~/.claude/scripts/validate-align-artifacts.sh` runs after the audit and after each fix; mend what it reports. `--strict` makes its warnings fail; `--quiet` is for hooks. It wants:

- `scan-report.md`: the rule map, and a line for each of AL-01 to AL-34: `checked`, `N/A`, `blocked`, `NOT RUN`, `Live` or `routed`.
- each ledger row: the rule it breaks with its line, a proof class, a verb from the 21, equal `gaps_in` and `gaps_closed` when finished, and an approval on every VC row. A structure row does not add lines.
- commits named `align/<phase>/<id>: …`, touching only the row's files; the rule files unchanged.
- `final-report.md` ending with `## Actionable next steps` and one ready command in a bash block for each row not closed.

The script does not check the visual or computed-style difference, that coverage did not fall, or that the app starts. Do those yourself. A tool that only reads rules must also run `align-sweep-gate.py` by hand.

Parallel work follows [`agent-fanout.md`](agent-fanout.md).

## Plan

`--plan` runs steps 1 to 3 of the page, edits no source, moves no ledger row, and writes `.claude/plans/align-<slug>-<YYYYMMDD-HHmm>.md` with the headers and Plan ID of [`plan-flag.md`](plan-flag.md). Print the path, the ID and one line, then exit. `--dry-run` writes no file at all.

One step per row with its class, verb and proof; its files are the outputs; the rule lines it cites are inputs; "only the 21 verbs", "tests read-only" and "a visible change needs a person's approval" are constraints; the ladder, lint, types and tests are the verification.

This is not `ai/align/plan.md`, the phased plan of `/align-plan` that `/align-fast <N>` runs; `/execute-plan` cannot read that one.

## A run over several days

A first run lists the modules in the ledger and does the first. A later one takes the next module with unfinished rows. A named scope skips ahead.

```
### orders [done | in-progress | blocked | pending | archived]
- Files walked: 28 · Findings closed: 22 / 22 · Commits: 22 · Diff: -64 lines
- By class: AL-11(9), AL-05(5); routed: 4
```

| Flag | Does |
|---|---|
| `--status` | counts from the ledger, says when `progress.md` is stale, changes nothing |
| `--resume` | goes on with the module in progress |
| `--reset <module>` | does one again |
| `--refresh` | adds new modules as pending, marks removed ones archived, keeps the rest; fixes nothing |
| `--re-audit` | ignores stored verdicts and checks every row again; what is back is `halted`, then fixed in the same run |
| `--ignore-ledger` | the same from nothing: backs up `ai/align/*` to `*-<iso>.bak.md`; exemptions in ADRs still count |
| `--restart` | backs up the progress file and sets every module to pending; commits stay |
| `--surface-blockers` | prints every halted row |
