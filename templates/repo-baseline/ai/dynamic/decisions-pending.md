# Decisions pending (informal → formal)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Decisions made in a conversation, a PR or a stand-up, held until they prove durable: many are reversed within days, and an ADR for each is clutter.

## Format per entry

```
### <YYYY-MM-DD> — <short decision title>
Made by: <person / pair / team>
Source: <conversation / PR #N / standup / Slack thread link>
Lifespan so far: <N> days

Context: <what problem prompted this — 2-3 sentences>

Decision: <what was decided — one sentence>

Reasoning: <why this over alternatives>

Alternatives considered: <list>

Code changes that implement it: <file:line + commit refs as they happen>

Status: AWAITING PICK (a decision card with no pick yet: `Decision: none yet`) | WATCHING (just decided) | VALIDATED (held up 2+ weeks + ≥2 implementations) | PROMOTED → ADR-NNNN | REVERSED (reason)
```

## Promotion criteria

Into `ai/decisions/<NNNN>-<slug>.md` when ALL hold:
- at least 2 weeks with no reversal;
- **≥2** real code changes carry it;
- it is an architectural or strategic choice that would outlast the people who made it, not a tactical call.

`/promote-decision <id>` (learning pack) writes the ADR; without it, copy `ai/decisions/_template.md`.
