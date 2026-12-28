---
name: telemetry-config-scan
description: "Checks the config of the OpenTelemetry collector, log shipper, Loki, Prometheus scrape and Grafana dashboards: signals dropped, never scraped, kept forever, panels that show nothing. Not alert rules (alert-rule-lint)."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: telemetry-config-scan

Find the pipeline and dashboard config that drops, hides or never collects a signal the code emits. Read-only.

**Few files: read every config and dashboard whole and put each class to it.** More: `bash <this skill's folder>/scripts/telemetry-config-scan.sh [root]` from the repository root; the group number is the class (order from [`keydiff.awk`](scripts/keydiff.awk), panels from [`dash.py`](scripts/dash.py)). Then `bash …/scripts/config-tools.sh <the copies folder it printed>` runs each tool's own validator on copies (Alloy inside a chart: [`blk.awk`](scripts/blk.awk)). `NOT-RUN` did not run. Never run a tool that rewrites (`lokitool rules lint`, `dashboard-linter --fix`) in the project, and never touch a cluster.

**A validator that passes proves the file loads, nothing more:** none reports processor order, unused parts, or retention that never deletes. Judge the file production mounts, a chart **as rendered** at the pinned version; a dev config with debug output and short retention is right.

## Classes (the number is the §)

1. **Order, unused parts, a config that does not load** (medium; high when production cannot start). `memory_limiter` first, then samplers and droppers, then enrichment, `batch` last. An unused scrubber means personal data is not scrubbed (tell security). An exporter removed in the pinned version stops the start.
2. **Delivery that gives up, or grows without end** (medium; high on the only path). Retry or queue off; retry for ever with no memory or disk cap; no `memory_limiter`; an endpoint name that does not resolve from where it runs. A queue lost on restart is hardening.
3. **Tail sampling that decides on half a trace** (medium). Two or more replicas with no balancer by trace id in front; `decision_wait` shorter than real traces; an `always_sample` policy, which makes the others pointless.
4. **An id as a log stream label** (high per request or user; medium per tenant or path). Parsing a field is not promoting it; structured metadata is safe.
5. **A shipper past its life** (medium). Promtail gets no fixes since March 2026: move to Alloy.
6. **Retention that never deletes** (medium). Loki `retention_period` with `retention_enabled` false or absent, or enabled with no `delete_request_store`; the Prometheus flag against what the docs promise.
7. **Not scraped, or printed instead of sent** (medium; high when a paging rule reads the metric). Each monitor's labels and namespace against the server's selectors: **an empty selector takes all, an absent one takes none**. `scrape_timeout` above the interval; a detailed `debug` exporter in production.
8. **Panels that mislead** (low; medium on a service board): a counter with no `rate`; a literal window under twice the scrape interval (`$__rate_interval`); no unit; a datasource uid nothing provisions; a selector that names no metric; no rate, errors or duration. One finding per board.

Not here: personal data in telemetry, collector permissions → security. SDK samplers → `trace-propagation-scan` §9. Metric labels → `metric-hygiene-scan` §1. Rules in Loki or Grafana → `alert-rule-lint`. Retention against an SLO period → `slo-rule-scan` §6. Storage cost → finops. Proxy access logs → infrastructure `edge-reliability-scan`.

## Prove it

The definition and what should use it, side by side; `V208` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). §2 and §3: the copied collector against a scratch sink that answers 503 for 30 seconds, counting what arrives, or that test written out. §4 needs `logcli series --analyze-labels` at an address the user gave, else `NO-DATA(loki)`. A fix never renames `debug` to `logging`, or widens a selector to all without reading what else it takes.

## Output

One line per finding, one per class, all eight:

```
deploy/loki.yml:24 [report-with-fix] medium §6: retention_period 744h, but retention_enabled is false at :28, so logs are never deleted.
  Fix: enable it with delete_request_store. Proof: both lines; -verify-config fails without the store.
Class coverage: otelcol 0.150 · §1 checked (2 files, 1 finding) · §4 checked (3 label maps, 0), live NO-DATA(loki) · dashboard-linter NOT-RUN
```

`[report-flagged]` names the unproven link and the command that settles it. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
