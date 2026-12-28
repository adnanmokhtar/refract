Updated: <YYYY-MM-DD>

# Project Status

What is happening right now. **Hard rule A06**: the `Updated:` line at the top and a `## Recent Changes` section are required; Phase 5 verification halts without either.

## Overview

<one paragraph: what this product does, who uses it, what current phase / maturity stage it is in>

- **Domain**: <ecommerce / lms / fintech / healthcare / saas-b2b / ...>
- **Stage**: <idea | prototype | MVP | paying customers | scale | mature | sunsetting>
- **Phase / sprint**: <e.g., "Phase 2 — Monetization, Day 4 of 7-day plan">

## In-flight work

- <task — link to PR / issue / ADR / runbook>
- <task — link>

## Recently shipped (last 30 days)

- <YYYY-MM-DD> — <feature / fix> — <one line>
- <YYYY-MM-DD> — <feature / fix> — <one line>

## Up next (next 30 days)

- <next task>
- <next task>

## Tech debt / known issues

- <item — owner — rough effort — impact>

## Open architectural decisions

Detail in `ai/dynamic/decisions-pending.md`.

- <pending decision — what's blocking>

## Recent Changes (<YYYY-MM-DD>)

### <Change title>

- **What changed**: <one paragraph>
- **Why it changed**: <one paragraph or ADR link>
- **Migration path** (if breaking): <how callers / consumers update>
- **Follow-ups left**: <link to next ADR / TODO / issue>

One `### <Change title>` block per significant change, newest first: a feature shipped, an ADR merged, a major upgrade, an incident (link its `ai/failures/_index.md` entry). Existing blocks are never rewritten, `--refresh` included; past ~300 lines the oldest move to `ai/dynamic/changelog.md`.
