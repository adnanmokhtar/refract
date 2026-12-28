---
name: migration-rehearsal
description: "Runs a migration on a restored production-size copy and measures its time, its locks, the method the engine really chose and the rollback. For how long a change will take, what it will block, or whether it can be undone. Never on production."
kind: skill
pack: database
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# migration-rehearsal

A migration that takes 80 ms on a small database can hold a lock for twenty minutes on the real one. Every number here comes from a real run on a real copy.

**You need** the latest backup restored on the **same engine and major version**, cut off from production, personal data masked. **Stop and say so** when the copy is empty, partial or a sample (its times do not scale up), or when the only database is production.

Commands: `references/postgres.md` or `references/mysql.md`.

1. **Restore**; write down how (snapshot or logical dump) and the disk type.
2. **Baseline**: rows, size, indexes, the schema dump.
3. **Watch locks** from a second session, started before the change.
4. **Prove the method**: was the table rewritten, or which algorithm did the engine accept? A fast run does not prove a light change.
5. **Apply**, timed: `time <migration tool> <up>`.
6. **Smoke test** with the new code.
7. **Roll back**, timed, and dump the schema again: the difference from step 2 must be empty.

## What a rehearsal cannot show

- The queue behind one long production transaction: judge it from production's open transactions, on its own line, never as "no locks".
- Blocking of users, when the copy is idle: give the lock's mode and how long it was held.
- Bloat: a fresh restore is tidier and faster.
- A duplicate-key error that appears only with writes running during an online build.

No restore possible: `pt-online-schema-change --dry-run` checks the approach only. Report `PARTIAL: dry run only, no timing`.

## Output

```
Migration: <ref>     Engine: <engine> <version>     Restore: <snapshot | logical dump>, <disk>
Target:    <table> (<rows> rows, <bytes>), <n> indexes
Forward:   method <asked> → <accepted | refused: reason> · <time> · <lock mode> held <time> · definition lock waited <time>
           blocked: <statements, from the lock log>
Rollback:  <time> · <lock mode> held <time> · schema restored: <yes, difference empty | no: difference>
Verdict:   <held> against a limit of <n> s → <ship as is | split: expand and contract | book a window>
```

Every field is captured; one left in brackets makes the report `INCOMPLETE`. No time without the `time` output, no "no locks" without the lock log, no "rollback works" without the empty difference, no "metadata only" without step 4.
