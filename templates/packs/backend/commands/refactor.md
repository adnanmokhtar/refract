---
description: "Refactors, splits, renames or cleans up backend code without changing what it does: routes, fields, codes, statuses and order stay exactly as clients see them."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /refactor [<scope>]

## Pack overlay: backend

Follow [`commands/refactor.md`](../../../../commands/refactor.md) with the verbs of [`refactoring-sweep`](../../code-quality/skills/refactoring-sweep/SKILL.md). Two rules are added here.

### 1. What a client can see does not change

Could a client that never redeploys tell the difference? Then it is a contract change, not a refactor: a response or request field, a route, an error `code`, a status, a header, **the order of a list**, an event or job payload. Those go by `ai/patterns/api-contract.md` § Evolution rules, then `api-versioning.md`.

Run the contract or snapshot tests before and after. A red one is a finding about your change, not a snapshot to update.

### 2. Wire it the way its siblings are wired

Same container, same provider style, same place of construction. Cite the sibling at `<path:line>`. A second style of injection is not a refactor.

Speed: `/optimize` or `/optimize-query`. Work across services: `/optimize`.

### Under `/task`

**Dispatched by `/task`** (`card=`, `record=`): the card's run record goes into `record=` as the run goes ([`card-run-record.md`](../../../snippets/card-run-record.md)) — `run.json` with the tier and the `dispatch`, `design.md` read by `plan-critic` before the first edit above trivial, and `review.md` from the one review rule's reviewers (§ 5 there), each stamped by `persist-review.sh` — exactly as the canonical [`commands/refactor.md`](../../../../commands/refactor.md) says. A copy without it builds and writes no record, and `/task` stops the card as a stale install.
