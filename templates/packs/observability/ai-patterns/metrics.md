---
name: metrics
description: "Pattern: Metrics (RED + USE + Business)"
kind: ai-pattern
pack: observability
---

# Pattern: Metrics (RED + USE + Business)

> **Hard rule:** every service exports rate, errors and duration per route (RED), use and waiting per limited resource (USE), and at least one business count. Names are stable. Every label has a known, small set of values: never a user, a request, an order, an email, an IP or a raw URL. A metric that no panel or alert reads is not added.

Not for a one-off script: an exit code and a log line are enough.

## What to register

One middleware records requests (counter: method, route **template**, status) and duration (histogram, seconds) for every route; a gauge for waiting on the tightest pool or queue; a counter of the main business event by outcome. From nothing: one service first, with one board (`dashboards.md`) and one SLO alert.

- `sum(rate(x[5m]))`, never `rate(sum(x))`: the sum hides each counter's reset.
- A summary's percentiles cannot be combined across replicas; a histogram's can.
- **Names:** the base unit in the name (`_seconds`, `_bytes`), `_total` on a counter. A domain metric carries its domain (`orders_placed_total`). A generic one keeps the shared name (`http.server.request.duration`, in Prometheus `http_server_request_duration_seconds`) and is told apart by `job` or `service.name`; a prefix per service breaks every shared panel. If the repo has another convention, follow the repo.

## Cardinality: multiply, do not guess

`series = ∏(distinct values per label) × replicas` (a classic histogram multiplies again by its buckets). 3 statuses × 20 routes × 6 replicas = 360; × 200 tenants = 72,000; × 10,000 tenants = **3,600,000**. Prometheus advises about 10 values per label, and another design past about 100. For tenants: label the few largest, the rest under `other`; the full id goes on logs, traces and exemplars, where it costs no series.

## Histogram buckets

**Put a bucket edge exactly at the SLO's threshold.** A classic histogram can only count at an edge; between edges it guesses.

With no SLO yet, the OpenTelemetry advice for `http.server.request.duration`, in seconds, so services stay comparable: `[0.005, 0.01, 0.025, 0.05, 0.075, 0.1, 0.25, 0.5, 0.75, 1, 2.5, 5, 7.5, 10]`. Long jobs: `[1, 5, 10, 30, 60, 300, 1800]`.

A native or exponential histogram needs no edges, but check the server's version (Prometheus: experimental from 2.40, stable in 3.8) and that it is scraped (`scrape_native_histograms`; the default is on only from 4.0). Emitted and not scraped means no data and no error.

## Alerts and testing

Page on what users feel, through the SLO burn (`slo.md`); a cause is a ticket, unless running out is certain and near. Every alert needs a partner for "the number stopped arriving" (`absent()`, or the backend's no-data rule).

Hit the endpoint, scrape, assert the series and its labels. In CI, count distinct label sets after a normal test run and fail above the metric's budget.
