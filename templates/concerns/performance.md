---
name: performance
description: Cross-cutting cost-per-invocation rules, applied to surfaces the perf pack never reaches
kind: rule
concern: C2
---

# Performance

## Hard rule

Every surface knows its **cost per call** and **what multiplies it** as the system grows. A fix carries a before and an after measurement; an unmeasured one (memoising a cold path) is itself a finding. This file covers what the performance pack does not reach.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `ab-testing` | assignment computed per request; exposure logged on the hot path |
| `admin` | lists with no paging: fine at 100 rows, dead at 100,000 |
| `ai` | whole documents sent; same prompt not cached; retries multiply spend |
| `auth` | hash cost tuned on a laptop; session looked up on every request |
| `compliance` | an export scans every table in series with no time limit |
| `feature-flags` | evaluated inside a loop, or remotely with no local cache |
| `file-upload` | the file held in memory; a scan blocks the answer |
| `i18n` | every locale sent to every client |
| `ledger` | a balance summed from all history on each read |
| `moderation` | every item through every provider before it is served |
| `multi-tenant` | one pool, so one slow tenant stalls all |
| `notifications` | rendered per recipient; provider called in series |
| `payment` | reconciliation fetches all history instead of from the last cursor |
| `scheduling` | availability expanded over the whole horizon per query |
| `settings` | layers resolved from source on each read |
| `subscriptions` | renewals in one unbounded batch |
| `webhook` | sent in series, so one slow receiver holds the queue |

## The usual miss, by kind of project

- **`server`**: work in a loop that could be one batch
- **`browser`**: a library imported for one function
- **`mobile`**: work on the UI thread
- **`cli`**: a file read again per step

## Fixes

Batch · stream · move out of the loop · cache with a bound · page · keep a running total · move off the hot path · split the pool.
