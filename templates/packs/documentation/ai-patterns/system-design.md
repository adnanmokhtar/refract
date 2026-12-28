---
name: system-design
description: "The form of a system design document, written and reviewed before the code when a feature crosses services or is hard to reverse. Not for one decision (adr-template) or a change inside one module."
kind: ai-pattern
pack: documentation
---

# Pattern: System Design Document

**It does not ship without:** goals a test can decide, a failure table, two or more refused alternatives with reasons, a cited source for each load number (`path:line` or dashboard), what forced it, and the ADRs that record its choices. "The current architecture supports this" names the files that prove it.

Three pages beat thirty.

```markdown
# <System>: System Design

Status: Draft | Under review | Accepted | Superseded · Author · Date

## Context
Why now: the need or the incident, cited.

## Goals
1. <n> requests a second at p95 under 250 ms.
2. A region can be lost and service is back within 15 minutes.

## Non-goals

## High-level architecture
Drawn by `@doc-writer` from the real modules. Before the code exists, draw it and label it
`Status: intended, not yet verified against a dependency graph`; redraw it afterwards.

## Data model
Tables with key fields and relations. Which service owns writes to each.

## API surface
Per endpoint: request, response, who may call it, errors.

## Key flows
Sequence diagrams for the two or three journeys that matter most.

## Consistency
Per entity: what is always consistent, what lags and by how much, how a conflict is settled.

## Load
Today, in six months, in two years, each cited. The first bottleneck and what is done about it.

## Failure modes
| What fails (each dependency, each call between services) | How likely | What the user sees | What we do |

## Security
Who may do what, tenant isolation, encryption, audit log, the regulations that apply.

## Observability

## Running it
Deploy, roll back, back up and restore, runbooks.

## Open questions
Each with an owner and a date.

## Alternatives considered

## Rollout
What ships first, what waits, what is behind a flag. How we know it worked, against the goals.
```
