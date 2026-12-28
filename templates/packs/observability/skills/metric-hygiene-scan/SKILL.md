---
name: metric-hygiene-scan
description: "Checks metrics, cardinality and health endpoints: labels that explode, jobs with no metric, wrong units, buckets or types, readiness that always says ok. Not alert rules (alert-rule-lint) or the collector (telemetry-config-scan)."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: metric-hygiene-scan

Find the metrics that explode, mislead or are missing, and the health routes that lie. Read-only.

**About 40 files or fewer: read every file whole and put each class to it.** Larger: `bash <this skill's folder>/scripts/metric-hygiene-scan.sh [root]` from the repository root; the group number is the class. `NOT-RUN` was not looked at.

**Gate.** No metrics client in `0a` and no metric registered: §1 to §6 are `N/A (no metrics library)`; §7 and §8 still run. A helper that builds labels (`routeLabel(req)`) hides the value from a search: read it. The wrapper in `2c` settles every job behind it. Client behaviour: [`references/clients.md`](references/clients.md). One registry, helper or wrapper is one finding with many sites.

## Classes (the number is the §)

1. **A label with no bound** (high), an OTel attribute or StatsD tag too. Safe: a route template **with unmatched URLs folded into one value**, a closed enum. `tenant_id`: distinct values times replicas against `THR-OBS-CARDINALITY` before any verdict.
2. **Work nobody measures** (medium): no counter by outcome and no duration; a pool with no in-use and waiting gauge. A counter with no duration is hardening, unless an SLO or a deadline names the duration.
3. **Wrong unit or buckets** (medium; high when an SLI reads it). Milliseconds in a `_seconds` metric land in `+Inf`; the helper may divide. An SLO or alert threshold that is no edge of that metric's **own** list: open the registration (the default list has no 0.3).
4. **Wrong type** (medium): a gauge that only goes up; a summary or client-side percentiles averaged across replicas.
5. **Registered more than once** (low; medium when the second call throws on a request). Also a counter without `_total` (Python adds it).
6. **A metric nothing reads** (low), only when this repository holds the rules and dashboards; else `NO-DATA(<where>)`, never "dead". OTel and Micrometer names gain underscores, units and `_total` on the way.
7. **Readiness that always answers 200** (medium): the pod holds a pool, Redis or a broker client and the route returns a constant (`check([])` counts). The manifest's `readinessProbe` says which route it is; a lone `healthz` stays unconfirmed. A constant **liveness** route is right.
8. **Probes counted as traffic** (low to medium) in spans, or in the rate a rule or dashboard reads, unless filtered in **every** reader. The request-log half is `log-signal-scan` §5.

Not here: a selector that names no metric → `alert-rule-lint` §4. The SLI's threshold → `slo-rule-scan` §5. Loki labels, dashboards → `telemetry-config-scan`. Liveness on a shared dependency → performance `request-path-scan` §15. Probe manifests → infrastructure `k8s-availability-scan`. Personal data in a label → security `data-exposure-scan` § 6.

## Prove it

`V198` to `V201` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): scrape the registry production uses after driving the real entry point. `promtool check metrics` exits 3 on a lint hit; no binary → `blocked (promtool)`.

## Output

One line per finding, one per class, all eight:

```
api/src/metrics/http.ts:14 [report-with-fix] high §1: the route label is request.url, so every id makes a new series.
  Fix: request.routeOptions.url. Proof: V198, 100 ids give 100 series today.
Class coverage: gate open (prom-client 15) · §1 checked (2 hits, 1 finding) · §6 NO-DATA(dashboards outside the repo) · §7 checked (1, 0)
```

`[report-flagged]` names the unproven link and its test. Every metric, label and route you name exists in the repository. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
