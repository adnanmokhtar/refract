# Session digest

Loaded at every session start (first 140 lines). Derived: change `status.md`, `decisions/`, `conventions.md` or `dynamic/`, then `/refresh-knowledge`; an edit here is overwritten.

Last updated: <YYYY-MM-DD by knowledge-curator>

---

## Project (one-screen orientation)

- **Name**: <project-name>
- **Mission**: <one sentence from ai/project-goals.md>
- **Domain**: <ecommerce | lms | fintech | ...>  · **Stage**: <P1 MVP | P2 monetization | scale | mature>
- **Primary user**: <persona from ai/users-and-personas.md>
- **Stack**: <one-line list — backend / frontend / DB / queue / AI provider>

## Architecture (one-line shape)

<one line from `.claude/codebase-profile.md` § Architecture — the real layering, frameworks and signals (multi-tenant if detected, etc.)>

## Top conventions (the 5 you'll violate first if you don't read them)

1. <Convention 1 — from ai/_convention-cheatsheet.md of THIS project>
2. <Convention 2>
3. <Convention 3>
4. <Convention 4>
5. <Convention 5>

## Last 3 decisions (with link)

1. **ADR-NNNN** <YYYY-MM-DD>: <one-line decision>
2. **ADR-NNNN** <YYYY-MM-DD>: <one-line decision>
3. **ADR-NNNN** <YYYY-MM-DD>: <one-line decision>

## Top 3 active follow-ups (carried from prior sessions)

1. <follow-up — owner — deadline> (from `ai/dynamic/interaction-log.md`)
2. <follow-up>
3. <follow-up>

## Top 3 user corrections to NEVER repeat

1. <correction text from ai/dynamic/feedback-learned.md, once one exists> (corrected N×)
2. <correction text>
3. <correction text>

## In-flight phase (current focus)

<e.g., "Phase 2 — Monetization. Just finished: usage-tracking endpoints. Next: cost calculator.">

## Patterns currently emerging (watching, not yet formal)

- <pattern-name> (N occurrences, from `ai/dynamic/learned-patterns.md`)

## Drift findings (high severity, OPEN)

<count> high-severity entries in `ai/dynamic/drift-log.md`. Resolve before next release.

Which file to open for which task: `.claude/rules/read-codebase-deeply.md`.
