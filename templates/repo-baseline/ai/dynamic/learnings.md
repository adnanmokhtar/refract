# Learnings (raw observation sink)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Append-only sink for raw, unproven observations and corrections about how to work here: the first rung of `session-context → ai/dynamic/learnings.md → ai/conventions.md`. Recurring *code shapes* go to `learned-patterns.md`.

## Format per entry

```
### <YYYY-MM-DD> — <short observation>
Source: <session ref / commit / PR / user correction>
Seen: <count of times observed>

Observation: <what was noticed, or the correction the user gave>
Where: <module / layer / file this applies to — or project-wide>

Status: RAW (1-2 occurrences) | PROMOTE_CANDIDATE (3+ occurrences) | PROMOTED → ai/conventions.md | DISCARDED
```

## Promotion threshold

- 3+ occurrences of the same learning → `PROMOTE_CANDIDATE` → written into `ai/conventions.md`, the entry marked `PROMOTED`.
- One that fades or proves wrong → `DISCARDED` with a reason.

## Log

_Empty until the first entry._
