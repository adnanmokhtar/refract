---
description: "Use when asked to add or design alerts for a service: burn-rate pages, tickets, a heartbeat, a runbook for each page, every rule proved to fire."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /alert-design

Design alerts that fire when users are hurt and stay silent when they are not. Copy the alerts this repository already has: severity names, label and annotation
keys, burn windows, file place. Differ only when an incident or a measured number says so, and write that beside the rule.

## 1. Know

- The service, its critical journeys, who is on call and in what hours.
- Existing rules: run `alert-rule-lint` on them first. It gives the house style and the faults already there.
- **SLOs.** Every page burns against one. None: propose the row and have `slo-audit` write it (it is the only writer of `ai/runtime/slos.md`).
- Versions of Prometheus and Alertmanager from a file. A chart with no pinned version is unread: ask, or prove each rule on both majors.
- The metric names that really exist, and each job's scrape interval.

Ask only when: there is no sibling to copy, the signal is new to this repository, or past incidents show the sibling threshold missed one.

## 2. Choose

1. **Burn-rate alerts** for each SLO. `factor = budget share × period ÷ long window`; both windows must exceed `factor × (1 − objective)`. On 30 days:

   | Budget share | Windows | Factor | |
   |---|---|---|---|
   | 2% | 1h and 5m | 14.4 | page |
   | 5% | 6h and 30m | 6 | page |
   | 10% | 3d and 6h | 1 | ticket |

   Another period: compute again (13.44 on 28 days). A sibling set in `THR-OBS-BURN` (Pyrra 14, 7, 2, 1; a fourth 3× tier) is kept. The slow ticket is the one usually missing: a leak at exactly 1× trips no
   page. No `for` on these. One SLO from start to end: `/add-slo`.
2. **An outside probe** for each critical journey, with its own page that needs no inside metric (`synthetic-monitoring`).
3. **A heartbeat:** `absent(<main counter>{job="<exact job>"})` with `for: 5m`; a zero-traffic sibling for every ratio page; one always-firing Watchdog to a receiver outside.
4. **A few causes.** They page only when certain and near: disk full within hours by `predict_linear`, a certificate about to expire, lost quorum. Tickets: pool above 90%, a queue deeper than the consumer clears in five minutes,
   a certificate under 14 days. Never: CPU, one restart, one error, one slow query.

## 3. Write each rule

Severity, owner label, `runbook_url` on every page, why this threshold, when it resolves, a window of at least twice the job's scrape interval, `for` under
`THR-OBS-ALERT`, `$value` in annotations only, no personal data. A generated rule comes from its spec.

A runbook names a first action a tired person can do. `@incident-responder` writes it to `ai/runbooks/alert-<name>.md`, or as the runbooks already there are named. "Investigate" is not an action.

Words like "sensible default" or "industry standard" beside a threshold mean there is no reason: name the sibling alert or the number ([`hand-wave-grep.md`](../../../snippets/hand-wave-grep.md)).

## 4. Prove

1. `alert-rule-lint` on every file you touched: no open row on a rule you wrote; every selector exists; every file is loaded; each label set reaches the meant receiver.
2. Per page: a promtool test on the server's major where a breach fires and a blip does not; for a ratio, a full outage where the sibling fires. Commit it beside the rule. It fails when you break the threshold.
3. `burn-check.py` (`slo-rule-scan`) passes; a regenerated file equals the committed one.
4. `alert-rule-lint` §10 to §14: would this have fired in past incidents? No history: `NO-DATA(<source>)`.
5. Pages per shift within `THR-OBS-PAGE-BUDGET` (about two in 12 hours).

## Answer

```
| Alert | Severity | SLO it burns | Windows and factor | Proof | Runbook, first action | Status |
| checkout-fast-burn | page | checkout.success | 1h/5m, 14.4 | lint 0, fires, blip quiet | ai/runbooks/…: turn the flag off | ACTIONABLE |
```

`ACTIONABLE`: all of the above holds. `UNLINKED`: a page on a fixed threshold with no SLO and no certain cause: convert it or make it a ticket. `ORPHAN`: no runbook with an action, can never
fire, or reaches nobody. `NO-DATA(<why>)`: one link could not be checked, with the command that would.

`Status: COMPLETE` only when every row is `ACTIONABLE` and every SLO has its page and ticket tiers; else `INCOMPLETE`, each row named. Also write `ai/runtime/alerts.md`. Leave the operator two checks: trip each alert in staging
and see the right person paged; see it resolve.
