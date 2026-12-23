---
description: "Use when an align row proves larger or smaller than its tier while it is being fixed: changes the tier and writes what the new one needs. A permission gate never goes below heavy."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-promote-tier <finding-id> <trivial|standard|heavy> [--reason="<text>"]

The gate, the reviewer rule and the impact file all depend on `tier`, and only this command changes it after the scan.

## Refuse, and leave the row as it is

1. A demotion with no `--reason`.
2. A demotion below `heavy` of an AL-15 row that adds or touches a permission, tenant or auth gate, of a VC row on a shared component, or of a row whose `idiom_cited` is the project's gate, auth or tenant wrapper. No flag changes this. Name the row's class and trigger.
3. A row an owner pack closes (`owner` is not `align`): its tier is the owner's.
4. A status other than `detected`, `planned`, `in-progress`, `halted`, `pending-review`, `pending-approval`.
5. A promotion whose papers cannot be written: consumers you cannot list, no known reviewer. Never write the tier first.
6. A reason that names nothing: `probably`, `should be fine`, `looks mechanical`, `just a`. It names a count, a consumer, a symbol or a path.

The same tier again: say so and write nothing. The floor comes from the row's own fields, never from what the caller says; when unsure, `@align-evidence-auditor` derives it.

## Do

1. **Write what the new tier needs.** Standard: a reason of 20 to 200 characters in `notes`. Heavy: `ai/align/impact/<id>.md` with every consumer path, and `ai/align/halts/<id>-pending-review.md` for the reviewer. If one of them fails, keep the old tier.
2. **The row:** `tier`, and an entry in `tier_history` (from, to, when, why).
3. **`ai/align/_history.md`:** `<iso> promote-tier <id> <old>→<new> | reason: <text>`.

```
Tier: A047 standard → heavy
  Reason: package boundary; 3 consumers
  Written: ai/align/impact/A047.md, ai/align/halts/A047-pending-review.md
Resume: /align-phase <N> --start-from=A047
```

Always end with the resume command. When a phase now holds more than 3 heavy rows, say `/align-replan`.
