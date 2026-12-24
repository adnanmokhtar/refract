# Precedents: Observability (logs, traces, metrics, health, alerts, SLOs, telemetry pipeline)

The verifier opens this for a signal candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Observability. A match clears the candidate only when shown with a `file:line`, a lockfile line or a
tool row; the **Flips** evidence brings it back. Numbers are stable. [K?] marks a point nobody has settled: test it.

## The claim, restated

> When **[a dependency 5xx, a redelivery, an outage at zero traffic, SIGTERM]** reaches **[the path]**, **[the signal at file:line]** **[is absent /
> drops the error / never fires / fires on a blip / pages the wrong receiver / is dropped]**, so on-call **[cannot see / diagnose / is not
> paged]**, proven by **[the oracle]**.

First: is the rule file loaded, and which config does production load? A live question with no backend is `NO-DATA(<source>)`, never clean;
the static half still reports. Alerts are judged per rule, code per call site.

## Posting rules

- **P1** A line the diff did not touch is Pre-existing.
- **P2** Secrets or personal data in a sink, log injection, public health detail, source maps: security. A swallowed error: code-quality. Liveness on a shared dependency: performance. Manifests: infrastructure.
- **P3** What a linter already fails in CI is not posted; the finding is that the rule is off or not run.
- **P4** One wrapper, factory or template is one finding with N sites.

## Alerts and routing

1. **No `runbook_url` on a ticket or info alert** is fine. Flips: it pages.
2. **No `for:` on a Watchdog or multiwindow burn rule** is fine. Flips: a single threshold. 3. **`for` of hours on batch staleness** is fine at two or more cycles.
4. **A cause page that is certain and near** is right: disk full in hours, an expiring certificate, lost quorum. Never CPU over 80%.
5. **NaN at zero traffic** is fine beside a traffic-absent alert. 6. **A rate window of 2 to 4 scrapes** is style; under 2 is a bug.
7. **`match` / `match_re`** is low. 8. **`group_by: ['...']`** is fine to a webhook that dedupes. Flips: a pager or chat.
9. **A null root receiver** is fine when route tests with `--verify.receivers` cover every label set.
10. **Datadog no-data at its default on an error count** is right. Flips: a traffic or heartbeat monitor. 11. **Grafana "Keep last state"** with a companion rule is fine.
12. **Burn factors 14/7/2/1, or 13.44 on 28 days,** are right. Flips: the factor fails `budget × period / window`.
13. **4xx as good** is the convention. Flips: the team counts a 429 as its own failure.
14. **A 100% SLO is always a finding;** 99.999% when it relies on burn pages. 15. **A quiet service paging on one error** is a design issue.
16. **A promtool test with mocked series does not prove the metric exists.** 17. **`le="1"` and `[1m:1m]`** are clean on Prometheus 2.

## Logs, traces, metrics

18. **Health routes left out of traces, logs and SLIs** is right. Flips: no synthetic probe remains.
19. **`user_id` or `trace_id`** belongs in a log or span; as a metric or Loki label it is a fault. 20. **`trace_id` as an exemplar** is right.
21. **`tenant_id` as a label** needs the series arithmetic. 22. **pino `error(err, 'msg')` and `error({ err })`** are right; `{ error }` only with a serializer.
23. **SLF4J with a trailing throwable** keeps the stack; `"failed {}", e` filling the only placeholder is [K?].
24. **Python `exc_info=True`** equals `exception`. 25. **`start_as_current_span`** records the exception. 26. **Go `WithoutCancel`** keeps the trace.
27. **.NET `Task.Run`** keeps `Activity.Current`; `UnsafeQueueUserWorkItem` does not. 28. **The Java agent** covers executors and MDC when `-javaagent` is really set.
29. **A route-template label** is bounded; a raw path is not. 30. **Debug level** counts only in the file production loads.
31. **Audit logs are never sampled.** 32. **A hashed email is not anonymous:** security's.
33. **`tracesSampleRate: 1.0`** is fine with a sampler, off production, or at low traffic with a budget.
34. **A crash dump, HAR or support bundle** is a sink too. 35. **Collectors are production code:** canary, limits, capped fail-open.

## Verdicts

36. **"Noisy", "dead", "flapping"** need fire history; else `NO-DATA`.
37. **A metric or label in no file and no live series is invented.** Refute any finding or proposed query that names it.
38. **Nest `Logger.error(msg, err.stack)`** keeps the stack. 39. **A rethrow with `{ cause }` to a filter that logs it** is fine; logging twice is a duplicate.
40. **Fastify `request.log` and `PinoLogger` are bound to a request.** Jobs and crons need CLS or an id in the payload.
41. **Prometheus group `labels:`** count on 3.x; on 2.x the whole file fails to load.
42. **Generated rules** are fixed at their spec. 43. **OTel names gain a unit and `_total`:** ground the translated name.
44. **`process.exit` in a CLI** is fine. Flips: a server or worker after a log it expects to ship.

## Versions and tools

45. **Prometheus 3:** `le` is a float (`"1.0"`), a range of one scrape is empty, `.` matches newlines, Alertmanager API v1 is gone.
46. **Old `http.*` and `db.*` names fail as empty views;** `http/dup` is the declared double emit. 47. **Sentry JS 10 moved `sendDefaultPii` to `dataCollection`:** search both.
48. **dd-trace-py 3 dropped `DD_TRACE_SAMPLE_RATE`;** other tracers still read it. 49. **sentry-cli 3 dropped `sourcemaps explain`.**
50. **.NET 10 has CA1848 off.** 51. **Promtail is end of life** (2026-03-02); Alloy replaces it.
52. **Measured in Node:** pino `error('failed', err)` drops the error; `{ error: err }` writes `{}`; pino-http ids collide across replicas without `genReqId`; winston without `errors({ stack: true })` writes only the level.
53. **Exit codes:** promtool 1 is an error, 3 is lint; `amtool routes test` without `--verify.receivers` always exits 0; `otelcol validate` passes unused parts. `mimirtool`, `lokitool` and `dashboard-linter --fix` rewrite files: run on copies.

## Health

54. **Readiness covers what one pod can lose alone.** A fleet-wide fact there takes every pod out at once, so leaving it out is right. Flips: a pod's own dependency is unchecked.
55. **Probe traffic filtered in every selector that reads the series** is enough for metrics. Flips: one consumer does not filter.

## Do not dismiss with

"The alert has been quiet" (an empty query looks healthy) · "the rule file is in the repo" (loaded?) · "head sampling keeps errors" (it decides before the outcome) ·
"auto-instrumentation covers it" (this client, this version?) · "it is in a catch" (handled and unseen).
