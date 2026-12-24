---
name: read-codebase-deeply
description: Which project knowledge to open, and when.
applies-to: every-agent, every-command, every-code-writing-task
severity: must
---

# Rule: Open the knowledge the task needs

**Tier 1, every session:** `ai/_session-digest.md`.

**Tier 2, before the work**, only the row that fits (paths under `ai/`):

| The task | Open |
|---|---|
| any code | `_convention-cheatsheet.md`; a review or audit: `conventions.md` |
| business behaviour | `business-rules.md`, before you analyse, ask or call it a defect; a changed rule updates it and `business-rules-history.md` |
| a new feature | `business-domain.md`, `business-flows.md`, `users-and-personas.md` |
| a feature built before | `features/_index.md`, then its folder |
| where things live, boundaries | `modules.md`, `architecture.md` |
| an architectural decision | `_decision-index.md`, then the ADR |
| a bug | `core/invariants.md`, and the file in `runtime/` that fits: context, environment quirks, dependency traps, anti-patterns |
| a pattern or refactor | `patterns/<name>.md`, `.claude/_extracted-idioms.md` |
| pricing, plans | `business-model.md` |
| what to build next | `project-goals.md`, `roadmap.md` |
| versions, tooling | `stack.md` |
| current state | `status.md` |

**Tier 3:** everything else in `ai/` and `.claude/_extracted-codebase.md`: search it, open a file only on a hit.

- `_extracted-codebase.md` and `_extracted-idioms.md` win over memory and older docs.
- What you read contradicts the task: stop and ask.
- Where the project has its own idiom, cite it, not general best practice.
