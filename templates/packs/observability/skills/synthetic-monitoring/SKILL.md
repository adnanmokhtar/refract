---
name: synthetic-monitoring
description: "Use when asked whether login, checkout or another user journey is watched from outside: journeys with no probe, probes that only hit /health, one location, a probe that cannot page."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: synthetic-monitoring

Find the user journeys no outside check drives, and the checks whose failure tells nobody. Read-only.

## Run it

`bash <this skill's folder>/scripts/synthetic-monitoring.sh [root]` from the repository root: probe configs by tool, the journeys in routes and pages, every
probe's target, locations, SLO and alert path. `NOT-RUN` means that part was not looked at. Then compare by reading: for each
journey, which target drives it? Without Bash: read the route files, the pages and every probe config. Where a tool keeps its
locations: [`references/tools.md`](references/tools.md).

Two things a repository cannot show: probes made in a vendor's own screens, and whether a probed host serves this code. Without the vendor's list, §1
stays `[report-flagged]` with `NO-DATA(vendor synthetics inventory)`.

## A hit is a finding when all four hold

1. A user drives the journey from the internet. Not an admin page, an internal service or a webhook receiver.
2. The probe config is what runs: applied, deployed, scheduled. A script nothing schedules is no probe.
3. Nothing else covers it: the vendor's list, a probe on the API route the page calls, an ADR.
4. Two places show it: the route, and the target list without it. For §5, a promtool or routing test.

## The classes

**§1 A critical journey with no probe** (high on sign-in, checkout and payment; medium otherwise). Group routes and pages into journeys first: sign-in
page, login route and session refresh are one.

**§2 A probe that claims a journey and only reaches `/health` or the home page** (medium; high when it is the only one on payment or sign-in). A health
probe named as one is right.

**§3 One location** (medium). A regional network fault reads as an outage. One exporter inside the cluster sees no DNS, CDN or certificate fault.

**§4 A probe with no SLO** (medium). It draws a graph and nothing burns. Safe: ticket-only on purpose. The target comes from
`/alert-design` and `slo-audit`; never invent it here.

**§5 A failing probe that cannot page** (high on a critical journey). The alert also needs an inside metric (`and` with a 5xx rate), so it is silent exactly
when the inside looks fine; the probe is muted, paused or disabled; it notifies a channel no pager reads; no rule reads `probe_success` at all.

## Not graded here

`for`, runbooks and routes of the alert: `alert-rule-lint`. Burn sums: `slo-rule-scan` §2. A readiness route that lies, and probe traffic in the request
rate: `metric-hygiene-scan` §7 and §8. Real-user speed: performance `web-vitals-field`. Load tests and end-to-end suites on a pull request are not probes.

## Prove it

§1 to §4: the two lines side by side. §5: a promtool test with `probe_success` at 0 and the inside metrics healthy must fire,
and one bad sample must not; `amtool config routes test --verify.receivers` for the route (search `V204` and `V206` in
[`proof-oracles.md`](../../../../snippets/proof-oracles.md)).

A fix drives the journey on a test account that never places a real order, from two or more networks, and pages by itself. Never delete the
health probe, and never tie a probe page to an inside metric.

## Output

One line per finding, then one line per class, all five:

```
probes/login.tf:9 [report-with-fix] high §2: the only sign-in probe requests /health, so a broken sign-in stays green.
  Fix: a probe that signs in on a test account; keep the health probe.
Class coverage: 6 journeys, 5 probes, vendor list NO-DATA · §1 checked (6, 1 flagged) · §3 checked (5, 1) · §5 checked (2 rules, 0)
```

`N/A (no probe config)` fits §2 to §5 only. A high finding is confirmed only by a reader who did not find it
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
