# Failure catalog (don't-retry index)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Append-only catalog of approaches tried here that **failed**. Listed means already attempted: read "What to do instead" before reaching for the same idea.

Written by `/execute-plan` and `/verify-plan` (on PLAN VIOLATED) and by `/learn-from-task`.

## Format per entry

```
### <YYYY-MM-DD> — <short label for the failed approach>
Source: <session ref / commit / PR / plan id>
Where: <module / layer / file — or project-wide>

What was tried: <the approach, concretely>
Why it failed: <error / wrong result / contract violation / perf regression>
What to do instead: <the correct alternative, or "open question" if unknown>

Status: ACTIVE (still a trap) | RESOLVED (now works — see note) | SUPERSEDED
```

An approach that later becomes viable is marked `RESOLVED` with a note; the entry stays.

## Catalog

_Empty until a failed approach is recorded. Append-only — entries are never deleted, only re-statused._
