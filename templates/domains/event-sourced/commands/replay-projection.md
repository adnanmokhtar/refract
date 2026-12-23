---
description: "Use when a read model or view of an event-sourced system is wrong, stale, new or changed and must be rebuilt from its events, or to check that a rebuild is safe. Checks the code first, builds beside the live table by default, compares, then switches."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /replay-projection <view> [--drop | --shadow] [--aggregate=<id>] [--dry-run]

Build a view again from its events, without loss and without readers noticing. This command writes to a database.

| Option | What it does |
|---|---|
| none | goes on from the saved position |
| `--shadow` | builds a second table beside the live one, compares, and switches after a yes. The choice for a live system |
| `--drop` | empties the table and starts at zero. Readers see it empty until the end |
| `--aggregate=<id>` | builds one record again. The saved position does not move |
| `--dry-run` | writes nothing; says what would change |

## Stops

- **Name the host, the database and the tables first.** Production needs `CONFIRM_PROD_REPLAY=yes` set by a person for this run, and `--drop` there needs a second yes with the time it will take. Without them: `--dry-run` only.
- Never write to the event table.
- No lock on the view, or another runner active: stop. Two writers spoil it.
- Something in this view's code acts on the world (mail, payment, another service): stop and report it. A rebuild would do it again.
- Use the project's own rebuild tool. If there is none, say so and show the smallest one to add. Do not write one straight into production.

## How to run

1. **Read the view's code whole, freely, first**: its handlers, the functions for old shapes, the position store, the event types it should know, and who reads the table. Note everything wrong, of any kind, with `path:line`.
2. Put every question of `.claude/lenses/event-sourced-review.md` to this view. A BLOCKER is fixed before the rebuild, or the new table is wrong too. Refute first: drop a note only when you can quote what makes it right.
3. **Measure**: events to read per type, types with no handler, saved position, rows now, free disk. Try ten thousand events and work out the time.
4. **Run** in batches, position and rows together. Print real numbers from queries. Stopped half way: go on from the position.
5. **Prove it**: the number of records against the distinct streams in the log, sums of money, rows in one table and not in the other (both ways), five records built by hand from their events. Leave out records changed since you started.
6. **Explain every difference** before the switch. A difference is a fault in the old view, in the new one, or in the live runner.
7. **Switch** in one transaction: names, indexes, rights and position together. Keep the old table until someone agrees.

## Report

```
## /replay-projection <view>: <DONE | DRY RUN | STOPPED: <why>>   <host/database>
Events read <n> of <n>   types without a handler <list>   time <measured>
Rows before <n>, after <n>   only in old <n>, only in new <n>   sums <equal | difference>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <finding>  Fix: ...  Verify: ...
Way back: <old table, how to switch>
Cause: <why it was wrong, and what stops it coming again>
```
