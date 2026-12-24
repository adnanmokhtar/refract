---
name: metric-hygiene-scan
description: "Use when asked to check metrics, cardinality or health endpoints: labels that explode, jobs with no metric, wrong units or buckets, wrong metric type, readiness that always says ok."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: metric-hygiene-scan

Find the metrics that explode, mislead or are missing, and the health routes that lie. Read-only.

## Run it

`bash <this skill's folder>/scripts/metric-hygiene-scan.sh [root]` from the repository root: hits under one heading per class (the number is
the class below), then the classes with no hit. `NOT-RUN` means that class was not looked at. Without Bash, or on about 40 files or
fewer: read every file whole and put each class's question to it.

**Gate.** No metrics client in `0a` and no metric registered: §1 to §6 are `N/A (no metrics library)`; §7 and §8 still run.
Read every helper that builds labels (`routeLabel(req)`): it hides the value from a search. Read the wrapper in `2c` once: it settles
every job behind it. Client behaviour per stack: [`references/clients.md`](references/clients.md), only the row of the stack you found.

## A hit is a finding when all four hold

1. A production process feeds the metric, or a real probe calls the route.
2. Nothing already bounds or covers it: a route template, a metering wrapper, a unit conversion, a filter in every reader.
3. The installed client version behaves this way.
4. A scrape in a test shows it, or two places prove it (the declaration and what reads it).

One registry, label helper or wrapper is one finding with many sites.

## The classes

**§1 A label with no bound** (high). A raw URL or path, an id, an email, an error text or a trace id as a Prometheus label, an OTel metric
attribute or a StatsD tag. Safe: the route template (`request.routeOptions.url`, `req.route.path`, `scope["route"].path`,
`RoutePattern()`), a closed enum, unmatched URLs folded into one value; the id in a log, a span or an exemplar. `tenant_id`: multiply
distinct values by replicas and compare with `THR-OBS-CARDINALITY` before any verdict.

**§2 Work nobody measures** (medium). A route, job, consumer or cron with no counter by outcome and no duration; a pool with no in-use and
waiting gauge. Safe: a scheduler wrapper, a worker event hook, a base class or auto-instrumentation that meters it. A counter with no
duration is hardening, unless an SLO or a deadline names the duration.

**§3 Wrong unit or buckets** (medium; high when an SLI reads it). Milliseconds observed into a `_seconds` metric land in `+Inf`; names not
in base units; an SLO or alert threshold that is not an edge of that metric's own bucket list (the default list is 0.005, 0.01, 0.025, 0.05, 0.1,
0.25, 0.5, 1, 2.5, 5, 10: it has no 0.3). Open the registration and compare the numbers. Safe: `/ 1000` or `.Seconds()` on the line or in the helper.

**§4 Wrong type** (medium). A gauge that only goes up; a summary, or client-side percentiles, averaged across replicas; `avg()` of a
`quantile` series. Safe: a summary on one instance. `rate()` handles counter resets: that is not a fault.

**§5 Registered more than once** (low; medium when the second call throws on a request). A metric created inside a handler, a job or
a request-scoped class; a counter without `_total` (Python adds it by itself). Safe: module scope, `init()`, a constructor called once,
`getSingleMetric(name) ?? new Counter(...)`.

**§6 A metric nothing reads** (low). No rule, dashboard or SLO file names it, and this repository is where they live. If
dashboards live elsewhere it is `NO-DATA(<where>)`, never "dead". OTel and Micrometer names gain underscores, units and `_total`.

**§7 Readiness that always answers 200** (medium). The pod holds a database pool, Redis or a broker client and the readiness route
returns a constant (`check([])` counts). Confirm from the manifest's `readinessProbe` which route it is; a lone `healthz` stays
unconfirmed. Safe: a constant liveness route; a shared upstream or a schema check left out of readiness.

**§8 Probes counted as traffic** (low to medium). Health and `/metrics` hits make spans or enter the request rate that a rule or
dashboard reads. Safe: excluded at the source, or filtered in every reader, or grouped `by (route)`. The request-log half belongs to
`log-signal-scan` §5.

## Not graded here

A selector that names no metric: `alert-rule-lint` §4. The SLI's own threshold: `slo-rule-scan` §5. Loki labels and dashboards:
`telemetry-config-scan`. Liveness that checks a shared dependency: performance `request-path-scan` §15. Probe manifests:
infrastructure `k8s-availability-scan`. Personal data in a label value: security `data-exposure-scan` § 6.

## Prove it

Boot the app in its own test harness with the registry production uses, drive the real entry point, scrape. §1: 100 random ids and paths,
the series count stays at the number of routes. §2: one run moves the counter and the duration. §3: one known duration lands in its finite
bucket, and `le="T"` exists. §5: a second request does not throw. §7: stop the dependency, readiness gives 503 while liveness stays 200, and it recovers.
§8: 100 probes add no span and no request. It fails before the fix. Pipe a scrape through `promtool check metrics` (exit 3 is a lint
hit); with no binary print `blocked (promtool)`. A promtool test with made-up series proves no metric exists. Recipes: search `V198` to
`V201` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md).

## Output

One line per finding, then one line per class, all eight:

```
api/src/metrics/http.ts:14 [report-with-fix] high §1: the route label is request.url, so every id makes a new series.
  Fix: request.routeOptions.url. Proof: V198, 100 ids give 100 series today.
Class coverage: gate open (prom-client 15) · §1 checked (2 hits, 1 finding) · §6 NO-DATA(dashboards outside the repo) · §7 checked (1, 0)
```

`[report-flagged]`: one link is unproven, and the line names it and its test. Every metric, label and route you name exists in the
repository. A high finding is confirmed only by a reader who did not find it
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
