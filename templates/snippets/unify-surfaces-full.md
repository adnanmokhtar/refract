---
purpose: What /unify-surfaces needs only sometimes, which is the progress and report files with their checker, and a run over several days. The command's page names the one section to open.
---

# /unify-surfaces: the rare cases

Read the section the page named, and no other.

## Files

`~/.claude/scripts/validate-unify-surfaces-artifacts.sh` checks these after each kind and at the end; mend what it reports.

`ai/unify-surfaces/progress.md`: the date, the stack, the scope and a summary of counts, then one block per kind:

```
### buttons [done | in-progress | pending | blocked]
- Inventory: 312 uses across 47 files
- Canonical: <BaseButton> src/shared/ui/BaseButton.vue (extended | extracted)
- Consumers migrated: 298 / 312 (14 skipped: 8 outside the scope, 6 need a variant)
- Wrappers extracted: 0
- Idioms updated: _extracted-idioms.md § Wrappers § Button
- Commits: 1
```

A finished kind must have `Canonical:`, `Consumers migrated:` and `Commits:`. `(extracted)` for a kind whose wrapper already existed is refused: extend that one. Run this check before you add the new wrapper to the idioms file, or a true extraction is refused too.

`ai/unify-surfaces/final-report.md` holds the page's report: `Not validated:`, `Risks:`, `Revert:`, and `## Actionable next steps` with a bash block.

Parallel work follows [`agent-fanout.md`](agent-fanout.md).

## A run over several days

A first run lists every kind with its number of uses and does the first. A later one takes the next pending kind. `--surfaces` picks one out of turn.

| Flag | Does |
|---|---|
| `--status` | prints progress, changes nothing |
| `--resume` | goes on with the kind in progress |
| `--reset <kind>` | does one again |
| `--refresh` | counts new uses, archives removed ones, keeps finished kinds |
| `--re-audit` | ignores stored verdicts and lists every kind again; a stray use that is back is moved in the same run. For after a merge that brought its own shapes |
| `--ignore-ledger` | the same from nothing: backs up `ai/unify-surfaces/*` to `*-<iso>.bak.md`; surfaces an ADR keeps apart still count |
| `--restart` | backs up the progress file and starts over; commits stay |
| `--surface-blockers` | prints every halted kind |
