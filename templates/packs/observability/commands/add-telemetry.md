---
description: "Use when asked to instrument a feature so its failures can be seen: logs, metrics, traces, an SLO-linked alert and a runbook, each proved to come out."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-telemetry <feature>

Add logs, metrics, traces and alerts to one feature, and prove each one comes out. `/add-metrics` and `/add-tracing` are this command for one signal: same rules,
same proof, a shorter table. Skip a feature that is off in production.

## The Premise

**The names already in this repository are the right names.** Find one instrumented sibling and copy its log fields, metric prefix, attribute keys and severity
labels. One exception: an old OpenTelemetry name (`http.url`, `db.statement`) is not copied; use the current one (`ai/patterns/tracing.md`) and say so. Check
names with [`instrumentation-parity.md`](../../../snippets/instrumentation-parity.md).

Ask only when: no sibling exists, two styles live side by side, or the feature cannot use the sibling's library. With no sibling, settle four things, write them in `ai/conventions.md`, and go on:

| Choice | Take |
|---|---|
| log field case | what the language's libraries already write; `trace_id` and `span_id` always so |
| request id | accept the incoming `traceparent` or id, else mint at the edge; carry it in the runtime's own context, never as a parameter |
| metric names | the metrics server's habit: `<domain>_<thing>_<unit>`, `_total`, `_seconds`; shared HTTP metrics keep their standard name |
| attributes | the OpenTelemetry name when there is one, else `<domain>.<field>` |

A project that prints to stdout: keep the calls, change the sink behind them, and add the ids there. One module changes, not every line.

## 1. Read

The feature's entry points and every step where it leaves the process: calls, queues, jobs. The logger, metrics and tracing setup. The sibling. Its SLO, if any. The Prometheus version from a file.

## 2. Write (`@telemetry-architect` designs it)

- **Logs:** one line per outcome with the ids, the tenant, the duration; a failure carries the error itself, so its type and stack arrive. 4xx at warn or below, 5xx at error, once.
- **Metrics:** a counter by outcome and a duration histogram in seconds with a bucket at the SLO threshold (`ai/patterns/metrics.md`). Labels come from closed sets. For `tenant_id`, multiply first: tenants × routes × statuses ×
  replicas; usually the top few plus `other`, and the full id in logs and traces.
- **Traces:** a span per operation and per outside call; the context carried over every hop.
- **Alerts:** on an SLO, by `/alert-design` step 2. No SLO: send to `/alert-design`; never write a fixed "errors above 1%".
- **Runbook** for each page, by `@incident-responder`, with a first action.
- Personal data and secrets are removed in the logger, not at each call. What counts is security's list; a hash is not removal.

## 3. Prove, signal by signal

| Signal | Proof |
|---|---|
| log | drive the failure through the real entry point, parse what the logger wrote: type, stack, ids, level |
| metric | scrape: the series and labels exist, one known duration lands in its bucket, 100 random ids add no series |
| trace | an in-memory exporter over every hop, with a real broker: one trace id on both sides, equal to the one in the log line; the sampler is ParentBased |
| alert | `alert-rule-lint` clean; a promtool test fires on the breach and not on a blip; it reads a series proved above; `burn-check.py` passes; the runbook file exists and names an action |

Recipes: `V189` to `V207` in [`proof-oracles.md`](../../../snippets/proof-oracles.md). Each metric is read by a dashboard or an alert.

## Answer

```
| Signal | Kind | Command, and what it showed | Status |
| orders_export_total | metric | scrape: series with outcome=ok,failed | ASSERTED |
| span: enqueue to consume | trace | exporter test over Redis: one trace id | ASSERTED |
```

`ASSERTED`: the command ran and showed it. `SKIPPED(<reason>)`: no way to run it here, so not proved. `FAILED`: it ran and the signal was missing or wrong. An `ASSERTED` with no
command and result is a false claim.

`Status: COMPLETE` only when every row is `ASSERTED`; else `INCOMPLETE`, naming each row and why. Leave the operator: one real request seen in each backend, one alert tripped to the right person. Update
`ai/observability.md`, `ai/runbooks/` and `ai/dynamic/changelog.md`.
