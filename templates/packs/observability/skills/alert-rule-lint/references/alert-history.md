# What the alerts did: §10 to §14

**No history, no verdict:** the row says `NO-DATA(<source>)`, never an estimate and never "probably fine".

- **Fires:** `ALERTS{alertname="…", alertstate="firing"}` at an address the user gave, Grafana state history, or a vendor's event list. A server that keeps less than the window: `NO-DATA(history shorter than window)`.
- **Pages:** a PagerDuty, Opsgenie or Grafana OnCall export (who acknowledged, linked incident) and today's schedule.
- **Budget** (§14): `ai/runtime/slos.md` and today's `slo-rule-scan` rows.

Windows: 90 days for §10, 7 and 30 days for §11. Print the window and which source answered.

**§10 DEAD** (medium; high on a critical SLO whose series is empty). No firing sample. Ask why, in this order: a row of §1 to §9 already says it cannot fire (credit that row); `count(<selector>)` is empty, so it is broken; the value never came near the threshold (a last-line safety net may be right: ask the owner); what it watches is gone (name the commit).

**§11 NOISY** (medium). Count incidents, not samples, against `THR-OBS-PAGE-BUDGET`. Flapping clears faster than its own `for` plus one evaluation; it may be a real fault that comes and goes, so read what users saw first.

**§12 ORPHAN** (low to medium). No owner label and a catch-all route, an owner off the schedule, or nobody acknowledged the last pages.

**§13 CAUSE-AS-PAGE** (medium). Of a §7 rule's fires, how many were linked to an incident, and how many came before users were hurt?

**§14 BURN GAP** (medium; high for an SLO with no burn alert). From the `slo-rule-scan` row, never by the look of a factor. Page tiers with no slow ticket (1× over 3 days) miss a leak that spends the whole budget. In the last incident that spent budget, did the fast page fire, and the slow ticket come before it was gone?

Never propose deleting an alert that a runbook, dashboard or incident names, or before its owner confirms.

## Output

```
alert history: 90d / 30d · fires: no address given · paging: export 1 July to 30 September
| Alert | file:line | Verdict | Evidence (query or export, and what came back) |
| NodeCpuHigh | rules/node.yml:14 | CAUSE-AS-PAGE | export: 31 incidents in 90d, 0 linked to a customer incident |
| ApiErrors | rules/api.yml:5 | NO-DATA(alert history) | needs ALERTS over 90d |
History status: INCOMPLETE, unmeasured: ApiErrors (+26 rules). Give a Prometheus address or a 90d export.
```

One verdict per rule, `OK` included; an empty evidence cell is a made-up verdict. Any `NO-DATA` makes this half `INCOMPLETE`: name each alert and what would close it. Under `/obs-audit` it is the *Alert behaviour* row, where `NO-DATA` does not change the verdict by itself.
