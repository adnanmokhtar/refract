# Interaction log
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

What each finished task did, decided and taught; grep it before trying an approach again. `session-log.md` is the raw per-session dump.

## Format per entry

```
### <YYYY-MM-DD> — <task name / one-line summary>
Type: feature | bug | refactor | spike | ops | review
Status: COMPLETE | IN_PROGRESS | ABANDONED
Files touched: <count + top paths>

What was done:
<2-3 sentences>

Decisions made:
- <decision> (→ if formal, link to ADR or pending-decision entry)
- ...

Patterns followed:
- <pattern from ai/patterns/ or learned-patterns.md>

Patterns introduced:
- <if any new pattern emerged → link to entry in learned-patterns.md>

User corrections / feedback:
- <if user redirected the AI → link to feedback-learned.md entry>

Open follow-ups:
- <issue / PR / TODO with owner + deadline>
```

## Curation rules

- Append after each significant task (`/learn-from-task` does); never a one-line edit or a formatting fix.
- Entries older than 90 days move to `ai/audits/interaction-log-archive-YYYY-Q.md`.
