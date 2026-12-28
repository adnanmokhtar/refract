---
name: synthetic-monitoring
description: "Checks whether login, checkout and other user journeys are watched from outside: journeys with no probe, probes that only hit /health, one location, a probe that cannot page. Not end-to-end tests or load tests."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: synthetic-monitoring

Find the user journeys no outside check drives, and the checks whose failure tells nobody. Read-only.

`bash <this skill's folder>/scripts/synthetic-monitoring.sh [root]` from the repository root lists journeys, probe configs, targets, locations, SLO and alert path (`NOT-RUN` was not looked at); which target drives each journey you compare by reading. Without Bash: the route files, the pages and every probe config. Where a tool keeps its locations: [`references/tools.md`](references/tools.md).

A repository cannot show probes made in a vendor's own screens, nor whether a probed host serves this code: without the vendor's list, §1 stays `[report-flagged]` with `NO-DATA(vendor synthetics inventory)`. A script nothing schedules is no probe; a probe on the API route the page calls covers the page.

## Classes (the number is the §)

1. **A critical journey with no probe** (high on sign-in, checkout and payment; medium otherwise). Sign-in page, login route and session refresh are one journey.
2. **A probe that claims a journey and only reaches `/health` or the home page** (medium; high when it is the only one on payment or sign-in).
3. **One location** (medium). One exporter inside the cluster sees no DNS, CDN or certificate fault.
4. **A probe with no SLO** (medium), unless ticket-only on purpose. The target comes from `/alert-design` and `slo-audit`; never invent it here.
5. **A failing probe that cannot page** (high on a critical journey): **the alert also needs an inside metric** (`and` with a 5xx rate), so it is silent exactly when the inside looks fine; muted, paused, sent to a channel no pager reads; no rule reads `probe_success`.

Not here: the alert's `for`, runbook and routes → `alert-rule-lint`. Lying readiness, probe traffic in the request rate → `metric-hygiene-scan` §7, §8. Real-user speed → performance `web-vitals-field`.

§5 is proved with `V204` and `V206` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): `probe_success` at 0 and healthy inside metrics must fire. A fix drives the journey on a test account that never places a real order, from two or more networks, and pages by itself; the health probe stays.

## Output

One line per finding, one per class, all five:

```
probes/login.tf:9 [report-with-fix] high §2: the only sign-in probe requests /health, so a broken sign-in stays green.
  Fix: a probe that signs in on a test account; keep the health probe.
Class coverage: 6 journeys, 5 probes, vendor list NO-DATA · §1 checked (6, 1 flagged) · §3 checked (5, 1) · §5 checked (2 rules, 0)
```

`N/A (no probe config)` fits §2 to §5 only. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
