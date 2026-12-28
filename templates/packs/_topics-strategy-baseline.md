# `_topics.md` fallback-strategy ledger

A topic's `fallback:` says what a project gets when its code gives no signal for it (`templates/phases/phase-4.2-apply.md § 4.2-AUTHOR step 2`): a **path** in the pack, copied word for word (what such a file may say:
`_fallback-baseline.md`), or the literal **`stub-from-sections`**, a stub made from the topic's `sections:`.

Check **3b** of `scripts/validate-pack-consistency.sh` asks one thing: **can this strategy deliver anything at all?** Nothing later catches it: an empty file counts as present.

- **`STUB-NO-SECTIONS`: always a FAIL, never ledgered.** The stub is built from `sections:`, so a missing key, `[]` or an empty list all emit an **empty file**, often beside a finished artifact of the same name.
- **`STUB-OVER-SOURCE`: FAIL if new, ledgered here.** The sentinel, while a finished artifact of that `kind:` and name ships in the pack. A pack may prefer a neutral skeleton, so a person decides.

**The ledger is 0 entries.** Check 3b fails when that sentence and the entries disagree.

## Working with this file

- **Repairing a topic**: point its `fallback:` at the artifact that ships, then delete its line. A line that no longer reproduces WARNs.
- **Adding a line**: only for a `STUB-OVER-SOURCE` you looked at and judged right. **The reason is mandatory**: without `# reason` the line suppresses nothing.
- **Regenerating**: `bash scripts/validate-pack-consistency.sh --record-strategy` keeps existing reasons and writes new lines without one, so they suppress nothing until a person fills them in.
- **Coverage**: `--coverage-report` prints percentages. They are never gated, because they run against the harm: a pack at 72% delivered four empty files, one at 50% none. The count of zero-delivery topics is gated instead,
  in [`_greenfield-budget.md`](_greenfield-budget.md).
- Format: `<pack>/<topic>  STUB-OVER-SOURCE  # reason`, one per line.

## Ledger

```
```

## Not in this ledger, deliberately

**`backend`'s nine sentinel topics** (`data-access`, `base-service`, `controller`, `mapper`, `dto-validation`, `database`, `dtos-mappers`, `controllers`, `events`) fire neither rule: they declare `sections:` and no artifact of
that name ships. That is the sentinel's proper use (`backend/_topics.md`).
