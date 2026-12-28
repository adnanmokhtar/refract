---
description: "Adds logs, metrics, traces, an SLO-linked alert and a runbook to one feature, so its failures can be seen, each proved to come out. For one signal only: /add-metrics, /add-tracing. Not to find gaps in a whole repo (/obs-audit)."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-telemetry <feature>

Every failure of this feature gives off a signal someone reads, and each signal is proved to come out. `/add-metrics` and `/add-tracing` are this command for one signal: same rules, same proof, a shorter table. Skip a feature that is off in production.

## The Premise

**The names already in this repository are the right names.** Find one instrumented sibling and copy its log fields, metric prefix, attribute keys, severity labels and libraries ([`instrumentation-parity.md`](../../../snippets/instrumentation-parity.md)). One exception: an old OpenTelemetry name is not copied; use the current one (`ai/patterns/tracing.md`) and say so.

Ask only when two styles live side by side, or the feature cannot use the sibling's library. With no sibling: field case as the language's libraries already write it; the request id accepted or minted at the edge and carried in ambient context; metrics `<domain>_<thing>_<unit>`; attributes by the OpenTelemetry name when there is one, else `<domain>.<field>`. Write the choice in `ai/conventions.md`.

A project that prints to stdout: keep the calls, change the sink behind them, and add the ids there. One module changes, not every line.

## What it needs (`@telemetry-architect` designs it)

Walk every step where the feature leaves the process: calls, queues, jobs.

- **Logs:** one line per outcome with ids, tenant and duration; a failure carries the error itself. 4xx at warn or below, 5xx at error, once.
- **Metrics:** a counter by outcome, a duration histogram in seconds with an edge at the SLO threshold; labels computed first (`ai/patterns/metrics.md`).
- **Traces:** a span per operation and per outside call; the context carried over every hop.
- **Alerts:** on an SLO, by `/alert-design` step 2. No SLO: send to `/alert-design`; never write a fixed "errors above 1%".
- **Runbook** for each page, by `@incident-responder`, with a first action.
- Personal data and secrets are removed in the logger, not at each call; what counts is security's list, and a hash is not removal.

## Prove, signal by signal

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

`ASSERTED`: the command ran and showed it. `SKIPPED(<reason>)`: no way to run it here, so not proved. `FAILED`: it ran and the signal was missing or wrong. An `ASSERTED` with no command and result is a false claim.

`Status: COMPLETE` only when every row is `ASSERTED`; else `INCOMPLETE`, naming each row and why. Leave the operator: one real request seen in each backend, one alert tripped to the right person. Update `ai/observability.md`, `ai/runbooks/` and `ai/dynamic/changelog.md`.
