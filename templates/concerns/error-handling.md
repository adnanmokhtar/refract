---
name: error-handling
description: Cross-cutting rules for the unhappy path; whether a failure is surfaced, contained, and recoverable
kind: rule
concern: C4
---

# Error Handling

## Hard rule

Every failure reaches someone who can act, and leaves a state a retry can recover from. The detector is the code-quality pack's `error-handling-scan` skill; `/quality-fix` closes its findings; outbound timeouts and retries are `@resilience-reviewer`'s when that pack is installed. This file holds the four outcomes and where to look first.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `audit-log` | the action succeeds and its record fails: a trail that is trusted and incomplete |
| `compliance` | an export or deletion finishes 6 of 8 stores and reports success |
| `multi-tenant` | a tenant half created, and a retry that expects a clean start |
| `settings` | a bad layer falls back to defaults in silence |
| `streaming-delivery` | endless retry with nothing shown; a licence failure looks like a network one |

## The four outcomes

Exactly one, chosen on purpose:

| Outcome | Right when | A finding when |
|---|---|---|
| **Propagate** | the caller can decide | it is swallowed |
| **Retry** | the failure passes | no bound or no backoff |
| **Compensate** | a partial effect must be undone | the partial effect stays |
| **Degrade** | less is better than nothing | it is silent, so an outage looks normal |

Failing open or closed are both valid when written down. An undeclared choice is the finding.

## The usual miss, by kind of project

- **`server`**: a catch that logs and returns null
- **`browser`**: a spinner that never ends
- **`mobile`**: a screen stuck after a failed refresh
- **`cli`**: exit 0 after a failed step

## Fixes

Surface to the caller · bound the retry · compensate · declare the degraded mode · fail the exit code · show the error state.
