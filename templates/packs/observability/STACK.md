# Observability pack: stack

Works with any structured logger, OpenTelemetry for traces and metrics, a metrics store with histograms, a trace store, a log store and an alerting tool. A repo that has only some of them gets those checks; the rest print N/A.

Examples use Node, Pino and the OpenTelemetry SDK. The equivalents:

| Node | JVM | Python | Go | .NET |
|---|---|---|---|---|
| `pino`, `pino-http` | Logback JSON encoder | `structlog` | `slog`, `zerolog` | Serilog |
| `@opentelemetry/api` | Micrometer Tracing | `opentelemetry.trace` | `otel` | `ActivitySource` |
| OTel or `prom-client` histogram | Micrometer `Timer` | `prometheus_client` | `prometheus.NewHistogram` | `Meter.CreateHistogram` |

The repo's own names (logger, helper, metrics prefix, rule folder) win: `_extracted-idioms.md` and `_extracted-codebase.md` § Observability.

## Enforcement

What a machine can hold, so a review need not:

- **Stdout ban:** the stack's linter (ESLint `no-console`, Ruff `T20`, `forbidigo`, Checkstyle), with one allow list for dev tools. **Whole objects in logs:** a semgrep rule.
- **Cardinality budget:** CI counts label sets after a normal test run.
- **Rules gate:** CI runs `promtool check rules` and the committed `promtool test rules` files on every loaded rule file, with pint or `rule-inventory.py`, on the server's Prometheus major. It must fail on a seeded bad rule. `/obs-audit` reports it as RULES GATE.

## Cross-pack boundaries this pack asserts

One owner per class, **when the owner pack is installed**; without it the detector that saw the row lists it, tagged `<class> (owner pack not installed)`, never graded here (`precedents/observability.md` P2). The last column is everything this pack may file for that class.

| Class | Owner | What observability keeps |
|---|---|---|
| A secret, token or personal data in any log, span, tracker event or sink; the redaction set; `sendDefaultPii` / `dataCollection` | **security** `data-exposure-scan` § 6 | The redaction *mechanism* in the logger and collector; `/obs-fix` re-runs that skill's canary after touching a logger, serializer or sink |
| Log injection (CR/LF into text logs) | **security** `injection-scan` § 10 | - |
| Public health or actuator details · publicly served source maps · inline notification secrets | **security** `data-exposure-scan` § 3 · `xss-scan` § 13 · `secret-scan-method` | "The tracker cannot symbolicate" (`error-tracking-scan` §3); `hidden` maps + delete-after-upload satisfy both |
| A dropped or swallowed error; a cause lost on rethrow | **code-quality** `error-handling-scan` | A handled failure with no signal (LG-01, `log-signal-scan` §1); an error log that loses its stack or type (LG-02, §2) |
| Liveness that checks a shared dependency | **performance** `request-path-scan` §15 | Readiness that lies (HC-01, `metric-hygiene-scan` §7), probe traffic in telemetry (HC-02, §8) |
| Probe presence, shape and timings in manifests; `terminationGracePeriodSeconds` | **infrastructure** `k8s-availability-scan` §2, `@k8s-reviewer` | - |
| PrometheusRule / ServiceMonitor / PodMonitor schema; collector and agent RBAC; proxy access-log format | **infrastructure** (`k8s-wiring-scan` §6, `k8s-api-version-scan` §2, `@k8s-reviewer`); RBAC breadth → **security** `iac-scan` § 3 | Whether a rule or monitor is *selected* (AL-22, `alert-rule-lint` §4; PL-09, `telemetry-config-scan` §7) |
| A CI job that runs promtool / pint but is masked | **devops** `pipeline-integrity-scan` §1–§3 | The RULES GATE's existence and power in `/obs-audit` |
| The graceful-shutdown chain (SIGTERM → drain → exit) | **devops** (code) · **infrastructure** (manifest) | Only the telemetry flush inside it (LG-06, `trace-propagation-scan` §5) |
| Canary analysis and post-deploy watch queries | **devops** (`progressive-delivery`, `monitor-deploy`) | The grounding technique: `rule-inventory.py --check=selectors` |
| Volume, series and retention cost in money | **finops** `@cost-reviewer` | The arithmetic: series, bytes per request, bytes per day |
| Native symbol upload (dSYM, R8 / ProGuard mapping) | **mobile** | Release, environment and process hooks for mobile tracker SDKs (`error-tracking-scan` §1–§2) |
| RUM / field Core Web Vitals | **performance** `web-vitals-field` | RUM ingestion, retention, label cardinality and dashboarding |
| Profiling | **performance** `/profile-perf` (ad-hoc, dev-time) | Always-on production profiling and its trace linkage |
| Audit logging | **security** (WHAT must be recorded, and for how long) | The pipeline that records it tamper-evidently |
| Trace coverage as a resilience target | **distributed-systems** | The span mechanics that satisfy it |

Inside the pack, one owner per output: `alert-rule-lint` owns the alerts, their files (§1 to §9) and behaviour (§10 to §14); `slo-rule-scan` owns SLO definitions, `slo-audit` attainment and the single write of `ai/runtime/slos.md`; `@sre-engineer` owns `ai/reliability/**`; `@incident-responder` owns `ai/runbooks/**`. The class → detector map is `ownership.json` rows `obs-logs` … `obs-pipeline`.
