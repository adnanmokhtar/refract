---
name: metrics
description: "Pattern: Metrics (RED + USE + Business)"
kind: ai-pattern
pack: observability
---

# Pattern: Metrics (RED + USE + Business)

> **Hard rule:** every service exports rate, errors and duration per route (RED), use and waiting per limited resource (USE), and at least one business count. Names are stable. Every label has a known, small set of values: never a user, a request, an order, an email, an IP or a raw URL. A metric that no panel or alert reads is not added.

**Use it** for any service with real traffic, and for every new endpoint or worker. **Not** for a one-off script: an exit code and a log line are enough.

## What to register

| Metric | Type | Labels |
|---|---|---|
| Requests | counter | method, route template, status |
| Duration | histogram, in seconds | method, route template |
| Waiting on the tightest pool or queue | gauge | pool or queue name |
| The main business event | counter | outcome, channel |

One middleware records the first two for every route, with the **template** (`/orders/:id`), never the filled path.

- **Counter:** only goes up. It returns to 0 at a restart, and `rate()` corrects that. Take the rate first, then the sum: `sum(rate(x[5m]))`, never `rate(sum(x))`. A gauge used as a counter loses the correction.
- **Histogram, not average, not summary:** an average hides the slow few, and a summary's percentiles cannot be combined across replicas.
- **Names:** lowercase, the base unit in the name (`_seconds`, `_bytes`), `_total` on a counter. A domain metric carries its domain (`orders_placed_total`). A generic one keeps the shared name (`http.server.request.duration`,
  in Prometheus `http_server_request_duration_seconds`) and is told apart by `job` or `service.name`; a prefix per service breaks every shared panel. If the repo has another convention, follow the repo.

## Cardinality: multiply, do not guess

`series = ∏(distinct values per label) × replicas` (a classic histogram multiplies again by its buckets).

| Labels on a request counter, 6 replicas | Series |
|---|---|
| 3 statuses | 18 |
| × 20 routes | 360 |
| × 200 tenants | 72,000 |
| × 10,000 tenants | **3,600,000** |

Prometheus advises about 10 values per label, and another design past about 100. For tenants: label the few largest and put the rest under `other`; keep the full tenant id on logs, traces and exemplars, where it costs no series.

## Histogram buckets

**Put a bucket edge exactly at the SLO's threshold.** A latency SLI counts requests under T, and a classic histogram can only count at an edge; between edges it guesses.

With no SLO yet, use the OpenTelemetry advice for `http.server.request.duration`, in seconds, so services stay comparable:

```
[0.005, 0.01, 0.025, 0.05, 0.075, 0.1, 0.25, 0.5, 0.75, 1, 2.5, 5, 7.5, 10]
```

Long jobs: `[1, 5, 10, 30, 60, 300, 1800]`. A native or exponential histogram needs no edges, but check two things first: the server's version
(Prometheus: experimental from 2.40, stable in 3.8) and that it is scraped (`scrape_native_histograms`; the default is on only from 4.0). Emitted and not scraped means no data and no error.

## Alerts on them

Page on what users feel, through the SLO burn (`slo.md`). A full pool, a deep queue or a busy CPU is a cause: a ticket, unless running out is certain and near (a disk full within hours).
Every alert needs a partner for "the number stopped arriving" (`absent()`, or the backend's no-data rule).

## Testing

- Hit the endpoint, scrape, and assert the series exists with the right labels and a value above zero.
- In CI, count distinct label sets after a normal test run and fail above the metric's budget.

## Starting from nothing

One service first: the client and its endpoint, the HTTP middleware, the tightest pool, one business counter, one board (`dashboards.md`), one SLO alert. Then the next service.

Sources: `prometheus.io/docs/practices/naming`, `.../practices/instrumentation`, `.../specs/native_histograms`, `opentelemetry.io/docs/specs/semconv/http/http-metrics`.
