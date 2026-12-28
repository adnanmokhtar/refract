---
description: "Adds counters, histograms or gauges to a service: rate, errors, duration and saturation, with bounded labels and right buckets, proved by a scrape. For logs and traces as well: /add-telemetry."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-metrics

`/add-telemetry` for metrics only: its § The Premise, proof table and status words apply. Types, names, buckets and the label sums: `ai/patterns/metrics.md`.

- **What:** rate, errors and duration per route, consumer or job; in use, waiting and errors per pool, queue or worker set; a business event worth a graph. No reader (dashboard, alert, SLO), no metric.
- **Where:** the shared middleware, job base class or scheduler wrapper, so new work is counted too. Registered once, at module scope.
- **Names:** your own metrics take a domain prefix, the standard HTTP ones keep their shared name; rules read the name **after** OpenTelemetry translates it.
- **Labels:** before adding any, distinct values multiplied, times replicas; write the number down. `tenant_id`: top few plus `other`.
- **Buckets:** one edge exactly at the SLO threshold, the rest to fit how long this work takes. Native histograms only when the server scrapes them.

**Prove it:** scrape after one request and one failure, the series are there; one known duration through the real code lands in its bucket and not in `+Inf`; 100 random ids and paths add no series; `promtool check metrics` is quiet, or `NOT-RUN`.

Answer with `/add-telemetry`'s table, one row per metric with the scrape and its result, the label sum, and its `Status`. Update `ai/runtime/metrics-catalog.md`. Alerts on these: `/alert-design`.
