---
name: alert-audit
description: "Use when on-call says there are too many pages, or an alert has not fired in months: dead, noisy, flapping or ownerless alerts, judged from the fire and paging history."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: alert-audit

Judge alerts by what they did: did it fire, how often, who acted, did it matter. That is in the alert and paging history, not in the
rule file. Read-only. **No history, no verdict:** the row says `NO-DATA(<source>)`, never an estimate and never "probably fine".

## What it reads

1. Today's `alert-rule-lint` rows for the same tree: the rule list, with owner label, tier and route. Without them, run that skill first. This
   skill never searches rule files itself.
2. Alert history: `ALERTS{alertname="…", alertstate="firing"}` at an address the user gave, Grafana state history, or a vendor's event list. If the server
   keeps less than the window: `NO-DATA(history shorter than window)`.
3. Paging history: a PagerDuty, Opsgenie or Grafana OnCall export (incidents, acknowledgements, who, linked incident), and the current schedule.
4. `ai/runtime/slos.md` and today's `slo-rule-scan` rows, for §5.

Windows: 90 days for dead, 7 and 30 days for noise. Print the window and which source answered.

## The checks

**§1 DEAD** (medium; high when it guards a critical SLO and its series is empty). Loaded, and no firing sample in the window. First ask why, in this
order: the lint already says it cannot fire (credit that row); its query returns nothing (`count(<selector>)`), so it is broken; the value never came
near the threshold (a last-line safety net may be right: ask the owner); what it watches is gone (name the commit).

**§2 NOISY or flapping** (medium). Count incidents, not samples. Budget: `THR-OBS-PAGE-BUDGET`, about two pages a shift. Flapping: it clears before anyone
can act, or faster than its own `for` plus one evaluation. A flapping alert may be a real fault that comes and goes: read what users saw before changing the rule.

**§3 ORPHAN** (low to medium). No owner label and a catch-all route, an owner no longer on the schedule, or nobody acknowledged the last pages.

**§4 CAUSE-AS-PAGE** (medium). A page on CPU, memory or another cause: of its fires, how many were linked to an incident, how many came before users were
hurt? Certain and near causes (disk full by prediction, certificate expiry) are right.

**§5 BURN GAP** (medium; high for an SLO with no burn alert). From the `slo-rule-scan` row, never by the look of a factor. Page tiers with no slow ticket (1× over 3 days)
miss a leak that spends the whole budget. In the last incident that spent budget, did the fast page fire, and did the slow ticket come before the
budget was gone?

Never propose deleting an alert that a runbook, dashboard or incident names, or before its owner confirms.

## Output

```
alert-audit: 90d / 30d · lint rows: 35 rules, today · alert history: no address given · paging: export 1 July to 30 September
| Alert | file:line | Verdict | Evidence (query or export, and what came back) |
| NodeCpuHigh | rules/node.yml:14 | CAUSE-AS-PAGE | export: 31 incidents in 90d, 0 linked to a customer incident |
| ApiErrors | rules/api.yml:5 | NO-DATA(alert history) | needs ALERTS over 90d |
Audit status: INCOMPLETE, unmeasured: ApiErrors (+26 rules). Give a Prometheus address or a 90d export.
```

One verdict per row: `DEAD`, `NOISY`, `ORPHAN`, `CAUSE-AS-PAGE`, `BURN GAP`, `OK`, `LINT(alert-rule-lint §N <code>)` for a fault the files already show, or
`NO-DATA(<source>)`. An empty evidence cell is a made-up verdict. Any `NO-DATA` row makes the run `INCOMPLETE`: name each alert and what would close it. Under
`/obs-audit` this is the *Alert behaviour* row, and `NO-DATA` there does not change the verdict by itself. A high row is confirmed only by a reader who did not find it
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, mark it `self-verified`.
