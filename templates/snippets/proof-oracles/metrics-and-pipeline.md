# Proof oracles: observability, metrics, probes and the pipeline

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure through the real entry point (or the real rule evaluation) and assert on the signal that is **emitted**. Tier **T** is a tool exit, **U** a test with capture, **L** a live backend, **S** a static trace. No reachable backend: `NO-DATA(<source>)`, never PASS.

- Read the Prometheus, Alertmanager, logger and SDK majors from files; a promtool test runs on the server's own major.
- Every metric, label or log field a test names exists in the repo inventory or a live series. A mocked series proves nothing.
- Tools run on copies in `${TMPDIR}`: `mimirtool rules lint` without `-n`, `lokitool rules lint` without `--dry-run` and `dashboard-linter lint --fix` rewrite in place.
- A fix that touches a logger, serializer or sink re-runs the redaction canary (`data-exposure-scan` § 6).

Settled questions: [`../precedents/observability.md`](../precedents/observability.md).

## Oracles

- **Registry scrape** (V198–V201): After randomized ids and paths the series count is bounded and holds only route templates; durations land in finite buckets; a bucket edge exists at each SLO threshold; each entry point observes a counter and a duration
- **Live series** (V198, V204): `count(<selector>) > 0` on the running server; label cardinality from the TSDB or `logcli series --analyze-labels`

## Registry scrape

prom-client `await register.metrics()`; Python `generate_latest(REGISTRY)`; Go
`testutil.CollectAndCount(c, "name")` and `testutil.ToFloat64`; Micrometer `SimpleMeterRegistry`.
Hit the entry point with 100 random ids and paths, then assert the metric's series count stays at
the number of route templates × the bounded label values (`THR-OBS-CARDINALITY`), and that no label
value is a raw path, id or error string. Pipe a scrape through `promtool check metrics` (exit 3 is a
naming lint, exit 1 an error). **Units and buckets (V199):** observe one known duration and assert
it lands in the finite bucket its seconds value belongs in (a ms value lands in `+Inf`), and that
`x_bucket{le="T"}` exists for each SLO threshold T. **Coverage (V200):** run each job, consumer and
cron handler once and assert its counter (with an outcome label) and duration moved. **Health
(V201):** stop the dependency; `/readyz` answers 503 while `/livez` stays 200; restore it and
readiness recovers; 100 probe hits leave span, log-line and RED-series counts unchanged.

## Class variants

### V198. Cardinality: registry scrape, live series (`metric-hygiene-scan` §1, §4; `telemetry-config-scan` §4)

- every `.labels` / `WithLabelValues` / `.With` / meter attribute site; relabel and `metric_relabel_configs`; collector `transform` / `attributes`; SDK Views; every Loki label map (Promtail, Alloy, Fluent Bit); DogStatsD tags; span names
- type misuse: a gauge used as a counter; a summary aggregated across instances
- pass: after randomized ids and paths the series count is bounded by `THR-OBS-CARDINALITY`; `trace_id` appears only as an exemplar (precedents § 20)

### V199. Units and buckets: registry scrape (`metric-hygiene-scan` §3; `slo-rule-scan` §5)

- every `observe(` with a duration (`Date.now() - t` into `_seconds`); every `_ms` name; every histogram bucket list against each SLO threshold in seconds; each SLI `le` on the running Prometheus version (integer `le` on 3.x)
- pass: samples land in finite buckets and `count(x_bucket{le="T"}) > 0` for every T

### V200. RED/USE coverage: per-entry-point scrape (`metric-hygiene-scan` §2)

- every handler family, consumer, cron and job, and every pool
- pass: running each entry point once moves its counter (with an outcome label) and its duration

### V201. Health: dependency kill + probe hits (`metric-hygiene-scan` §7–§8)

- readiness reflects each dependency one pod can lose on its own, and no fleet-wide fact (precedents § 54); liveness stays constant (a liveness that checks a shared dependency is performance `request-path-scan` §15, V47)
- probe paths excluded from tracing and access logs at the source, and from SLI metrics at the source or in every consuming selector (precedents § 55)
- pass: stopping the dependency flips `/readyz` to 503 only; 100 probe hits add 0 spans, 0 log lines and no SLI series

### V208. Pipeline: validate + key diff + staged config (`telemetry-config-scan` §1–§3, §7; shippers §5, Loki §4 and §6, dashboards §8)

- every collector config (agent and gateway): `memory_limiter` first, `batch` last, no unused component, `retry_on_failure` and `sending_queue` on every exporter, tail sampling behind a `loadbalancing` exporter keyed on `traceID`, no `debug` exporter at `verbosity: detailed` in production
- pass: `otelcol-contrib validate` exits 0 and the key diff and order check print nothing
- **shippers** (§5): every Alloy, Promtail, Vector and Fluent Bit config the deploy mounts, Helm-embedded River extracted from the chart values first. `alloy validate` exits 1 with the `file:line` of an undefined component, and `--config.format=promtail` validates a Promtail file by converting it; `vector validate --no-environment` checks config and VRL only, so a label map stays a key read; `fluent-bit -c <file> --dry-run` parses the config where a binary exists (none for macOS: the cell prints `blocked`). A Promtail image or chart in the production deploy is the end-of-life row whatever it validates to (precedents § 51)
- **Loki** (§4, §6): the rendered config, never the values file. `loki -verify-config` exits 1 on `${VAR}` without `-config.expand-env=true` (pass the flag only when the deploy does) and exits 0 on `retention_period` with compactor retention off, so retention is a key check: `retention_enabled: true` with a `delete_request_store`. Stream labels come from every label map (Promtail, Alloy `stage.labels`, Fluent Bit, Vector); their live cardinality is `logcli series --analyze-labels` (L, V198)
- **dashboards (DB-01..DB-05, §8):** every loaded board (a provisioning path, a ConfigMap with the sidecar label, rendered grafonnet). dashboard-linter runs on a copy with the scoped config; count its error rows, because it exits 0 without `--strict` while printing errors and `--strict` also exits 1 on a label warning. `dash.py` covers what the linter misses: a counter graphed raw behind a label selector, a literal window on a board with no datasource variable, a fixed datasource uid. Every panel selector is grounded in the metric inventory (precedents § 37), and an integer `le` is read on the server's major (§ 45)
- pass, shippers and Loki: every validator exits 0 on the deployed version, both retention keys are present, and no stream label holds a per-request id. Pass, dashboards: each loaded board has 0 error rows under the scoped rules and 0 `dash.py` flags, and every selector resolves
