---
description: "Use when asked to add metrics, counters, histograms or gauges to a service: rate, errors, duration and saturation, with bounded labels and right buckets, proved by a scrape."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-metrics

`/add-telemetry` for metrics only: its rules on copying the sibling's names (§ The Premise), its proof table and its status words apply. This page adds what is
special to metrics. Shapes, buckets and the label sums: `ai/patterns/metrics.md`.

1. **What to count.** A route, consumer or job: rate, errors, duration. A pool, queue or worker set: in use, waiting, errors. A business event worth a graph. Each one has a reader:
   a dashboard, an alert or an SLO. No reader, no metric.
2. **Where.** In the shared middleware, job base class or scheduler wrapper, so new work is counted too. Registered once, at module scope.
3. **Names and units.** Seconds, bytes, ratios, never milliseconds; counters end in `_total`. Your own metrics take a domain prefix; the standard HTTP ones keep their shared name. Rules read the
   name after OpenTelemetry translates it.
4. **Labels.** Method, route **template**, status, a closed reason. Never a path, id, email or error text. Before adding any: distinct values multiplied, times replicas; write the number down. `tenant_id`: top few
   plus `other`.
5. **Buckets.** One edge exactly at the SLO threshold, the rest to fit how long this work takes. Native histograms only when the server scrapes them.

**Prove it:** scrape after one request and one failure, the series are there; one known duration through the real code lands in its bucket and not in `+Inf`; 100 random ids and paths add no series;
`promtool check metrics` is quiet, or `NOT-RUN`.

Answer with `/add-telemetry`'s table, one row per metric with the scrape and its result, the label sum, and its `Status`. Update `ai/runtime/metrics-catalog.md`. Alerts on these: `/alert-design`.
