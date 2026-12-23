---
description: "Use when asked to backfill, reprocess or restate a warehouse table: limits, a side table, cost, checks against the live numbers, switch and way back. Writes a plan, never the live table. Not for a load that is itself broken (/data-fix)."
kind: command
pack: data-engineering
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /backfill-plan <model> [--from <date>] [--to <date>] [--reason "<why>"]

A backfill rewrites history and fails quietly: the numbers change and nobody knows why. This command writes the plan and its record. A person runs the switch.

**Three rules.** The new data goes to a side table (another table, a versioned dataset, separate partitions), never over the live one. The range, rows, bytes and cost are known before anything runs. The live totals are saved before the first chunk, or nobody can explain what moved.

Not this command: the normal run catching up a day; a query that writes nothing.

## 1. Refuse until these are settled

- **The load is safe to repeat.** Run `incremental-load-scan` on the model: §2 (key), §7 (overwrite) and §8 (backfill shape) are refuted or fixed, with V540, V546 and V550 shown on the side table. Not proven: `BLOCKED: loader gate`, with the run-twice recipe in the plan. Reading the code does not clear it. Without that skill, `/audit-pipeline` of the data-pipeline overlay may clear it.
- **May closed periods change?** If not, it is a business decision first. Who signs?
- **A way back:** the old version is kept somewhere.
- **Every reader is named** (`lineage-trace`, `NODE=model.<name>`); a `PARTIAL` trace is written in the plan as a gap.
- **The window is a parameter,** so a past date gives the same result each time.

`askPolicy` decides how the questions are put ([`ask-policy.md`](../../../snippets/ask-policy.md)).

## 2. Write the plan, six parts

1. **Range:** exact partitions, cut into chunks that can be retried alone. For each: rows, bytes, cost, time. Take them from `warehouse-scan-audit` and the platform's history for a normal day, times the chunk. Not readable: `UNKNOWN` and what access settles it, never a guess. Fixed capacity: `N/A (flat rate)`, and say what else will wait.
2. **Side table:** its name and how long it stays after the switch.
3. **Freeze:** which schedules stop, for how long, who starts them again. The normal run never writes the same partitions meanwhile.
4. **Before picture:** the query for the live totals per period, and where its result is kept.
5. **Checks** (§ 3), and the change you **expect** and why, written before the run.
6. **Switch and way back:** one step (partition swap, rename, view), its exact reverse, and the date after which it no longer works. Then which downstream models are rebuilt, and who is told, before the switch.

## 3. Checks before the switch, per chunk

`grain-probe` on the side table finds no duplicate · rows per period against live · each headline total against live and against the expected change · no fact without its dimension · the model's tests pass there · one period agrees with the source system · one chunk run twice changes nothing (V540; the range twice, V550).

**A change you did not predict stops the plan.** "Probably the fix working" is not a reason: find the rows.

## 4. Output

```
## /backfill-plan: <model>, <date>
Reason: <…>   Range: <from> to <to> (<n> chunks)   Expected change: <…>
Side table: <name>, kept <n> days   Freeze: <schedules>, by <role>, <window>
Total: <rows> · <bytes> · <cost> · <time>   Readers: <named>
| Chunk | Rows | Bytes | Cost | Time | Probe | Rows vs live | Totals vs live | Tests | Status |
Switch: <one step>   Way back: <its reverse>, until <date>
Status: APPROVED-FOR-CUTOVER | BLOCKED: <what is missing>
```

A chunk is `VALIDATED` (every check ran and matched), `UNEXPLAINED-DELTA` or `FAILED`. `APPROVED-FOR-CUTOVER` needs every chunk validated, the before picture saved, the way back dated and every reader told. Never `COMPLETE`: the switch is a person's act.
