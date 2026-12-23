---
name: observability
description: Cross-cutting rules for whether a surface can be diagnosed when it breaks at 03:00
kind: rule
concern: C3
---

# Observability

## Hard rule

Every surface emits enough to answer *is it broken, how badly, where* without a new deploy. Alerts fire on what users feel, and each names a runbook and an owner. **Totals hide slices**: a tenant, a locale, a codec or one import fails while the total stays green, so slice on purpose and accept the label cost knowingly.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `admin` | an action seems to succeed and does not; no metric on outcomes |
| `document-generation` | a document never arrives; queue depth and failures unmeasured |
| `i18n` | missing keys not counted, so users find them |
| `import` | rows missing; only the job's own success is visible |
| `multi-tenant` | one slow tenant never crosses a threshold |
| `scheduling` | double bookings and clock-change failures unmeasured |
| `settings` | a change has no effect; no signal on cache clearing |
| `streaming-delivery` | stalls are not 5xx: start time and rebuffering never collected from the player |

## The usual miss, by kind of project

- **`server`**: dashboards for the happy path only
- **`browser`**: measured in the lab, blind in the field (INP is field data)
- **`mobile`**: crashes tracked, slow frames not
- **`cli`**: failure looks like success to a pipeline

## Fixes

Count outcomes · slice by tenant · alert on the symptom · attach the runbook · collect from the player · count refusals.
