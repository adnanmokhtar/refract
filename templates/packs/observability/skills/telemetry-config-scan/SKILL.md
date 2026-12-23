---
name: telemetry-config-scan
description: "Use when asked to check the collector, log shipper, Loki, scrape or Grafana dashboard config: signals dropped, never scraped, kept forever, or panels that show nothing."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: telemetry-config-scan

Find the pipeline and dashboard config that drops, hides or never collects a signal the code emits. Read-only.

## Run it

`bash <this skill's folder>/scripts/telemetry-config-scan.sh [root]` from the repository root: hits under one heading per class, then the classes with
no hit. It reads component order with [`keydiff.awk`](scripts/keydiff.awk) and panels with [`dash.py`](scripts/dash.py). Then
`bash …/scripts/config-tools.sh <the copies folder it printed>` runs each tool's own validator on copies (Alloy inside a chart is extracted by
[`blk.awk`](scripts/blk.awk)). `NOT-RUN` means that lane did not run. Never run a tool that rewrites (`lokitool rules lint`, `dashboard-linter
--fix`) in the project, and never touch a cluster. Without Bash, or with few files: read every config and dashboard whole.

**A validator that passes proves the file loads, nothing more.** None reports processor order, unused parts, or retention that never deletes.

## A hit is a finding when all four hold

1. Production mounts this file. A dev, laptop or kind config with debug output and short retention is right.
2. A chart's config is judged as rendered, with the version the deploy pins.
3. No comment or ADR explains it.
4. Two places prove it (the definition and what should use it), or a tool on a copy.

## The classes

**§1 Order, unused parts, a config that does not load** (medium; high when production cannot start). `memory_limiter` comes first,
then samplers and droppers, then enrichment, `batch` last. Every receiver, processor, exporter and extension defined is used in a pipeline: an
unused scrubber means personal data is not scrubbed (tell security). Exporters removed in the pinned version stop the start.

**§2 Delivery that gives up, or grows without end** (medium; high on the only path). Retry or sending queue switched off; a forwarder that retries for ever with no memory
or disk cap; a pipeline with no `memory_limiter`; an endpoint name that does not resolve from where it runs. Safe: an on-disk queue; a debug copy.
A queue lost on restart is hardening.

**§3 Tail sampling that decides on half a trace** (medium). Two or more sampler replicas with no balancer by trace id in front; `decision_wait` shorter than
real traces; an `always_sample` policy, which makes the others pointless. One replica needs no balancer.

**§4 An id as a log stream label** (high per request or user; medium per tenant or path). A Promtail, Alloy, Vector or Fluent Bit label map that
promotes a request, trace, user or order id. Safe: structured metadata, or the id left in the line. Parsing a field is not promoting it.

**§5 A shipper past its life** (medium). Promtail in production gets no fixes: move to Alloy. A shipper config its own validator refuses.

**§6 Retention that never deletes** (medium). Loki `retention_period` with `retention_enabled` false or absent; enabled with no `delete_request_store`.
Prometheus: the retention flag against what the docs promise.

**§7 Not scraped, or printed instead of sent** (medium; high when a paging rule reads the metric). Compare each monitor's labels and namespace with the
server's selectors: an empty selector takes all, an absent one takes none. `scrape_timeout` above the interval. A port or path the service does not serve. A `debug` exporter at
detailed in the pipeline production loads.

**§8 Panels that mislead** (low; medium on a service board). A counter with no `rate`; a literal window under twice the scrape
interval, use `$__rate_interval`; no unit on seconds or a ratio; a datasource uid that exists nowhere else; a selector that names no metric; a
service board with no rate, errors or duration. Safe: a uid the stack provisions, a plain count, `$__range` for a top list. One finding per board.

## Not graded here

Personal data in telemetry, collector permissions: security. SDK samplers: `trace-propagation-scan` §9. Metric labels: `metric-hygiene-scan` §1.
Alert rules in Loki or Grafana: `alert-rule-lint`. Retention against an SLO period: `slo-rule-scan` §6. Cost of storage: finops. Proxy access
logs: infrastructure `edge-reliability-scan`.

## Prove it

The two lines side by side for order, unused, selection and retention. For §2 and §3 run the copied collector against a scratch
sink that answers 503 for 30 seconds and count what arrives, or write that test out. §4 and stored bytes need a live query
(`logcli series --analyze-labels`), only at an address the user gave, else `NO-DATA(loki)`. Search `V208` in
[`proof-oracles.md`](../../../../snippets/proof-oracles.md).

A fix never renames `debug` to `logging`, widens a selector to all without reading what else it takes, or excludes a board from the linter.

## Output

One line per finding, then one line per class, all eight:

```
deploy/loki.yml:24 [report-with-fix] medium §6: retention_period 744h, but retention_enabled is false at :28, so logs are never deleted.
  Fix: enable it with delete_request_store. Proof: both lines; -verify-config fails without the store.
Class coverage: otelcol 0.150 · §1 checked (2 files, 1 finding) · §4 checked (3 label maps, 0), live NO-DATA(loki) · dashboard-linter NOT-RUN
```

`[report-flagged]`: one link is unproven, and the line names it and the command that settles it. A high finding is confirmed only by
a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and
mark it `self-verified`.
