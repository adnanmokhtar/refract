# Proof oracles: observability, alerts and SLOs

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure through the real entry point (or the real rule evaluation) and assert on the signal that is **emitted**. Tier **T** is a tool exit, **U** a test with capture, **L** a live backend, **S** a static trace. No reachable backend: `NO-DATA(<source>)`, never PASS.

- Read the Prometheus, Alertmanager, logger and SDK majors from files; a promtool test runs on the server's own major.
- Every metric, label or log field a test names exists in the repo inventory or a live series. A mocked series proves nothing.
- Tools run on copies in `${TMPDIR}`: `mimirtool rules lint` without `-n`, `lokitool rules lint` without `--dry-run` and `dashboard-linter lint --fix` rewrite in place.
- A fix that touches a logger, serializer or sink re-runs the redaction canary (`data-exposure-scan` § 6).

Settled questions: [`../precedents/observability.md`](../precedents/observability.md).

## Oracles

- **promtool rule test** (V203, V204): one test fires at the failure point and one stays silent at a blip; annotations render; a total outage is not silent
- **pint and the rule inventory** (V203, V204): per rule, never per file: `alerts/for`, `alerts/annotation`, `alerts/template`, `alerts/comparison`, `promql/counter`, `promql/rate`, `promql/nan`, `alerts/absent`, `promql/impossible`; offline, or `rule-inventory.py --check=…` when pint is not installed
- **Live series** (V198, V204): `count(<selector>) > 0` on the running server; label cardinality from the TSDB or `logcli series --analyze-labels`

## promtool rule test

On a copy, one test file per page-tier rule, with series, `eval_time` and windows taken from the rule itself:

- sustained failure: **must fire**; `exp_annotations` prove the annotations render with the labels the expression keeps (AL-05);
- a blip shorter than the rule's `for`: **must stay silent** (`exp_alerts: []`);
- a ratio rule also gets a total outage, where its traffic-absent sibling must fire.

Use the binary of the server's major: Prometheus 3 makes ranges left-open and normalizes `le`, so a test that passes on 2.x can
fail on 3.x (precedents § 45). The input series are mocked, so a pass never proves the metric exists (precedents § 16): pair it
with the selector grounding below.

## pint and the rule inventory

`pint --offline lint <copy-of-rules>`; its online checks (`promql/series`) only with a Prometheus URL the user gave. Without pint,
`rule-inventory.py` (stdlib, shipped with `alert-rule-lint`) prints one JSON row per rule (group labels version-gated, precedents
§ 41) and checks with `--check=annotations,for,windows,selectors,prom3,value-in-labels,nan,absent,watchdog`; `--self-test` proves the parser.
`--check=selectors` finds what resolves nowhere: a never-fire candidate, HIGH Unconfirmed until a live `count(<selector>)`. A rule
file matched by no `rule_files` glob, or a PrometheusRule whose labels miss the Prometheus CR `ruleSelector`, is never loaded.

## Routes matrix

`amtool check-config am.yml`, then one case per {severity × team} label set the rules actually emit:
`amtool config routes test --config.file=am.yml --verify.receivers=<expected> severity=page team=payments`.
Without `--verify.receivers` amtool exits 0 whatever it resolves. The route tree cannot prove inhibition or mute timing: that needs
a containerised Alertmanager with `amtool alert add` and `amtool alert query` (L).

## Regenerate, validate and diff

- SLOs: `sloth generate -i <spec> -o "$TMPDIR/out.yml"` (or `pyrra generate --config-files='<specs>' --prometheus-folder="$TMPDIR/pyrra/"`), then `diff -u <committed> <generated>`: any drift is the finding. `burn-check.py` (shipped with `slo-rule-scan`) checks `factor = budget_fraction × period / long_window` and short window = long/12 against `THR-OBS-BURN` (Workbook 30d: 14.4 over 1h, 6 over 6h, 3 over 24h, 1 over 72h; Pyrra 14/7/2/1 on 28d-scaled windows).
- Collector: `otelcol-contrib validate --config=file:<copy>`, plus the two things it skips: a component referenced by no `service.pipelines.*`, and processor order (`memory_limiter` first, `batch` last).
- Shippers and stores: `alloy validate <cfg>`, `vector validate --no-environment <cfg>`, `fluent-bit -c <cfg> --dry-run`, `loki -config.file=<cfg> -verify-config -config.expand-env=true`, `refinery -c <cfg> -r <rules> --validate`.
- Dashboards: `dashboard-linter lint --strict <dashboard.json>`: without `--strict` it prints errors and exits 0.
- Semconv: start `weaver registry live-check --format json -o <out> --fail-on violation`, point the app's OTLP exporter at it, drive the traffic, send SIGHUP, read the exit code.

## Class variants

### V203. Rule annotations, labels and `for`: pint / rule inventory + promtool (`alert-rule-lint` §1–§2, §4)

- every surface: each `rule_files` glob, PrometheusRule CRDs (Helm templates and `additionalPrometheusRules*`), jsonnet mixins (fix the source, regenerate, diff), Mimir / Thanos / VictoriaMetrics / Loki rulers, Grafana-managed alerts (provisioning and `grafana_rule_group`), Datadog `message`, New Relic `runbook_url`, Honeycomb `description`, and the recording rules feeding them
- AL-01 / AL-02 a page with no `for` or a `for` past `THR-OBS-ALERT.page_for_max`; AL-09 `keep_firing_for` longer than `for` or past 30m on a page; AL-03 / AL-04 severity outside the vocabulary, a page with no `runbook_url`, any alert with no `summary`; AL-05 an annotation reading a label the aggregation dropped; AL-22 a rule never loaded
- pass: pint or `rule-inventory.py` prints nothing for the page tiers; promtool `exp_annotations` render; every rule file is loaded

### V204. Never fires, or fires on a blip: promtool fire/blip pair + grounding (`alert-rule-lint` §2–§6)

- AL-06 `$value` in labels; AL-07 no comparison; AL-08 a raw counter compared; AL-13 `rate` on a gauge or `rate(sum(…))`; AL-10 a selector that resolves in no inventory; AL-11 impossible PromQL; AL-12 a window under 2× the job's scrape interval; AL-16 a ratio with no traffic-absent sibling; AL-17 `absent` with no `for` or with a regex; AL-21 Prometheus 3 breakage (integer `le`, `[Xm:Xm]`, `holt_winters`, `.` in a regex)
- the **never-loaded** variant: a correct rule no `rule_files` glob or `ruleSelector` picks up
- pass: for each page rule a promtool test fires at the failure point and one stays silent at a blip, on the server's major; every selector is grounded (live `count(<selector>) > 0` when a backend is given); one traffic-absent companion per ratio; the rule is loaded

### V205. Missing-data story: vendor no-data check (`alert-rule-lint` §9)

- one no-data mechanism per signal, in every tool that alerts on it: `absent` / `absent_over_time`, Grafana `noDataState` / `execErrState`, Datadog `notify_no_data` / `on_missing_data`, New Relic `expiration_duration`, Honeycomb COUNT triggers (precedents § 10 is the error-count control)
- pass: a traffic or heartbeat signal that stops produces an alert in every tool that watches it

### V206. Routing: routes matrix (`alert-rule-lint` §7–§8)

- **Proof**: every emitted {severity × team} label set reaches the receiver the design names; `amtool config routes test --verify.receivers` exits 1 on mismatch
- every Alertmanager (root, per-tenant, `AlertmanagerConfig` CRDs) and Grafana notification policy; a `severity=warning` set that reaches the pager (SY-02); deprecated keys; timers after inheritance; receivers no route reaches
- pass: the routes test passes for every set; `check-config` is clean; inhibition is proven in a containerised Alertmanager (L)

### V207. SLO burn: regenerate and diff + burn arithmetic (`slo-rule-scan` §1–§4, §6)

- **Proof**: `sloth generate` / `pyrra generate` from the committed spec diffs empty against the committed rules; the burn arithmetic holds
- generated rules are regenerated, never hand-edited (precedents § 42); vendor SLO objects with burn alerts; every environment's objective; a 100 % objective (precedents § 14); TSDB retention ≥ the SLO window or a long-term store
- an SLI that counts 4xx as bad or only `code="500"` (precedents § 13): replay 404s and the SLI does not move
- pass: regenerate-and-diff is empty, `burn-check.py` passes against `THR-OBS-BURN`, the fast-burn promtool test fires and the slow leak tickets
