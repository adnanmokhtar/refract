# What the alerts did: §10 to §14

Open it when on-call says there are too many pages, or an alert has not fired in months. The rule file cannot answer: only the history can.
**No history, no verdict.** The row says `NO-DATA(<source>)`, never an estimate and never "probably fine".

## Where the history is

- **Fires:** `ALERTS{alertname="…", alertstate="firing"}` at an address the user gave, Grafana state history, or a vendor's event list. A server that keeps less than the
  window: `NO-DATA(history shorter than window)`.
- **Pages:** a PagerDuty, Opsgenie or Grafana OnCall export (who acknowledged, linked incident) and today's schedule.
- **Budget:** `ai/runtime/slos.md` and today's `slo-rule-scan` rows, for §14.

Windows: 90 days for §10, 7 and 30 days for §11. Print the window and which source answered.

## The checks

**§10 DEAD** (medium; high on a critical SLO whose series is empty). No firing sample in the window. Ask why, in this order: a row of §1 to §9 already says it cannot
fire (credit that row); `count(<selector>)` is empty, so it is broken; the value never came near the threshold (a last-line safety net may be right: ask the owner);
what it watches is gone (name the commit).

**§11 NOISY** (medium). Count incidents, not samples, against `THR-OBS-PAGE-BUDGET`. Flapping: it clears faster than its own `for` plus one evaluation. That may be a real
fault that comes and goes: read what users saw before changing the rule.

**§12 ORPHAN** (low to medium). No owner label and a catch-all route, an owner no longer on the schedule, or nobody acknowledged the last pages.

**§13 CAUSE-AS-PAGE** (medium). §7 found a page on a cause: how many of its fires were linked to an incident, and how many came before users were hurt?

**§14 BURN GAP** (medium; high for an SLO with no burn alert). From the `slo-rule-scan` row, never by the look of a factor. Page tiers with no slow ticket (1× over 3 days) miss a
leak that spends the whole budget. In the last incident that spent budget, did the fast page fire, and did the slow ticket come before the budget was gone?

Never propose deleting an alert that a runbook, dashboard or incident names, or before its owner confirms.

## Output

```
alert history: 90d / 30d · fires: no address given · paging: export 1 July to 30 September
| Alert | file:line | Verdict | Evidence (query or export, and what came back) |
| NodeCpuHigh | rules/node.yml:14 | CAUSE-AS-PAGE | export: 31 incidents in 90d, 0 linked to a customer incident |
| ApiErrors | rules/api.yml:5 | NO-DATA(alert history) | needs ALERTS over 90d |
History status: INCOMPLETE, unmeasured: ApiErrors (+26 rules). Give a Prometheus address or a 90d export.
```

One verdict per rule, `OK` included. An empty evidence cell is a made-up verdict. Any `NO-DATA` makes this half `INCOMPLETE`: name each alert and what would close it. Under
`/obs-audit` it is the *Alert behaviour* row, and `NO-DATA` there does not change the verdict by itself.
