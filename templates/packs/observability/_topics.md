# Observability pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

Every `fallback:` is the source file itself, copied whole when the repo gives no signal. A detector with no surface to read prints N/A,
so `always` is safe: a repo with no logger, metrics or tracer needs the pack most. `slo-rule-scan` needs `alert-rule-lint` beside it
(`burn-check.py` imports `rule-inventory.py`).

```yaml
- name: telemetry-architect
  kind: agent
  triggers: { logger_lib_detected: true }
  extracts_from: _extracted-codebase.md § Observability (logger / metrics / tracer detected)
  sections: [persona, current_stack, what_to_instrument_per_request, sampling_strategy, dashboard_recommendations, output_format]
  fallback: agents/telemetry-architect.md
  cite_evidence: strict

- name: observability-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability + sample handlers + the sibling service per signal
  sections: [persona, contract, halt_conditions, detector_dispatch, axis_ownership, sibling_divergence_check, emit_and_assert_closure, output_format]
  fallback: agents/observability-reviewer.md

- name: sre-engineer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Tests + § Observability + ai/runbooks/ if exists
  sections: [persona, slo_definition_for_this_app, runbook_authoring, alert_design, postmortem_template]
  fallback: agents/sre-engineer.md

- name: incident-responder
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules + § Observability + ai/runbooks/incident-response.md if exists
  sections: [persona, severity_definitions, comms_template, rollback_decisions, postmortem_required]
  fallback: agents/incident-responder.md

- name: structured-logging
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (logger lib) + sample log calls
  sections: [one_line, levels, error_arguments, correlation_id, redaction, transport, migration]
  mirror_existing: true
  fallback: ai-patterns/structured-logging.md

- name: metrics
  kind: pattern
  triggers: { metrics_lib_detected: true }
  extracts_from: _extracted-codebase.md § Observability (metrics) + sample counters
  sections: [what_to_register, cardinality, buckets, alerts, testing, starting_from_nothing]
  mirror_existing: true
  fallback: ai-patterns/metrics.md

- name: tracing
  kind: pattern
  triggers: { tracer_lib_detected: true }
  extracts_from: _extracted-codebase.md § Observability (tracer)
  sections: [set_up, manual_span, attribute_names, sampling]
  mirror_existing: true
  fallback: ai-patterns/tracing.md

- name: slo
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (SLOs + error budgets) + ai/runtime/slos.md if present
  sections: [sli_menu, error_budget, multi_window_burn_rate, slo_as_code]
  mirror_existing: true
  fallback: ai-patterns/slo.md

- name: audit-logging
  kind: pattern
  triggers: { signal_confirmed_any: [compliance, payment, multi-tenant] }
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" (audit trail + retention regime)
  sections: [record, tamper_evidence, real_values, retention_by_regime]
  mirror_existing: true
  fallback: ai-patterns/audit-logging.md

- name: profiling
  kind: pattern
  triggers: { signal_confirmed: performance_critical }
  extracts_from: _extracted-codebase.md § Observability (profiler) + runtime
  sections: [profile_types, choosing_one, trace_linkage]
  mirror_existing: true
  fallback: ai-patterns/profiling.md

- name: dashboards
  kind: pattern
  triggers: { metrics_lib_detected: true }
  extracts_from: _extracted-codebase.md § Observability (dashboards / provisioning tool) + existing boards + alert rules
  sections: [three_levels, as_code, links_and_questions]
  mirror_existing: true
  fallback: ai-patterns/dashboards.md

- name: observability-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability + § Anti-patterns
  sections: [project_specific_first, no_console_log, structured_only, correlation_required, error_logging_pattern, secret_redaction]
  mirror_existing: true
  fallback: rules/observability-principles.md

- name: add-telemetry
  kind: command
  triggers: { always: true }
  fallback: commands/add-telemetry.md

- name: alert-audit
  kind: skill
  triggers: { metrics_lib_detected: true }
  fallback: skills/alert-audit/SKILL.md

- name: log-signal-scan
  kind: skill
  triggers:
    logger_lib_detected: true
    OR_grep_evidence: "\\b(logger|log|LOG|LOGGER)\\.(error|warn|exception)\\(|\\bconsole\\.(log|error)\\(|NestFactory\\.create|\\bprint\\(|System\\.out\\.print"
  extracts_from: _extracted-codebase.md § Observability (logger libraries and versions, request-log config, exception filters, job processors)
  fallback: skills/log-signal-scan/SKILL.md

- name: alert-rule-lint
  kind: skill
  triggers:
    metrics_lib_detected: true
    OR_grep_evidence: "^\\s*-\\s*alert:|kind:\\s*PrometheusRule|additionalPrometheusRules|^rule_files:|resource \"(datadog_monitor|newrelic_nrql_alert_condition|grafana_rule_group|honeycombio_trigger)\""
  extracts_from: _extracted-codebase.md § Observability (Prometheus / Alertmanager versions, rule and monitor locations)
  fallback: skills/alert-rule-lint/SKILL.md

- name: synthetic-monitoring
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (probe configs: k6, Checkly, blackbox, synthetics Terraform: and the route table)
  fallback: skills/synthetic-monitoring/SKILL.md

- name: add-metrics
  kind: command
  triggers: { metrics_lib_detected: true }
  fallback: commands/add-metrics.md

- name: add-tracing
  kind: command
  triggers: { tracer_lib_detected: true }
  fallback: commands/add-tracing.md

- name: trace-propagation-scan
  kind: skill
  triggers:
    tracer_lib_detected: true
    OR_grep_evidence: "OTEL_(EXPORTER_OTLP|TRACES_SAMPLER|SERVICE_NAME|PROPAGATORS)|-javaagent:|opentelemetry-instrument|ddtrace-run|dd-trace|tracesSampleRate|traces_sample_rate"
  extracts_from: _extracted-codebase.md § Observability (tracer, SDK and instrumentation versions, start commands, queue clients)
  fallback: skills/trace-propagation-scan/SKILL.md

- name: metric-hygiene-scan
  kind: skill
  triggers:
    metrics_lib_detected: true
    OR_grep_evidence: "@nestjs/terminus|MapHealthChecks|management\\.endpoint\\.health|/(healthz|readyz|livez)\\b|@Get\\(['\"](health|ready|live)"
  extracts_from: _extracted-codebase.md § Observability (metrics client and version, registry module, health routes, probe paths)
  fallback: skills/metric-hygiene-scan/SKILL.md

- name: alert-design
  kind: command
  triggers: { metrics_lib_detected: true }
  fallback: commands/alert-design.md

- name: slo-audit
  kind: skill
  triggers: { metrics_lib_detected: true }
  fallback: skills/slo-audit/SKILL.md

- name: error-tracking-scan
  kind: skill
  triggers:
    api_surface_detected: true
    OR_grep_evidence: "@sentry/|sentry[-_]sdk|getsentry/sentry-go|io\\.sentry|Sentry\\.AspNetCore|@bugsnag/|\"rollbar\"|@datadog/browser-rum|firebase-crashlytics|@Catch\\(|@ControllerAdvice|exception_handler\\("
  extracts_from: _extracted-codebase.md § Observability (tracker SDKs and versions, bundler plugins, process types and start commands, global exception filters)
  fallback: skills/error-tracking-scan/SKILL.md

- name: slo-rule-scan
  kind: skill
  triggers:
    metrics_lib_detected: true
    OR_grep_evidence: "^version:\\s*\"?prometheus/v1|kind:\\s*(PrometheusServiceLevel|ServiceLevelObjective)|apiVersion:\\s*openslo/|\\*\\s*\\(1\\s*-\\s*0?\\.\\d|resource \"(datadog_service_level_objective|honeycombio_slo|newrelic_service_level)\""
  extracts_from: _extracted-codebase.md § Observability (SLO specs and generators, burn-rule files, the SLO registry, TSDB retention)
  fallback: skills/slo-rule-scan/SKILL.md

- name: obs-audit
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (logger, tracer, tracker and metric-client versions; Prometheus / Alertmanager image tags, chart pins and the Prometheus CR spec.version: an unpinned chart leaves the Prometheus major UNREAD) + process types and entry points + rule, Alertmanager, SLO, collector, shipper and dashboard locations + the test harness and the CI rules gate
  sections: [understand, organize, retrieve, generate, update, validate, improve]
  fallback: commands/obs-audit.md

- name: obs-fix
  kind: command
  triggers: { always: true }
  fallback: commands/obs-fix.md

- name: add-slo
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (metrics client, rule surfaces, SLO specs and generator) + ai/runtime/slos.md
  sections: [premise, when_to_use, inputs, understand, lane, retrieve, generate, update, validate, output, halts, related]
  fallback: commands/add-slo.md

- name: triage-errors
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (the error tracker or log backend and its env names) + the deploy ledger or release tags
  sections: [understand, organize, retrieve, generate, update, validate, improve]
  fallback: commands/triage-errors.md

- name: investigate-incident
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (log, metric and trace sources) + ai/runtime/deploys.md + ai/runbooks/
  sections: [premise, when_to_use, inputs, understand, hypotheses, fan_out, adjudicate, update, validate, output, halts, hard_rules, related]
  fallback: commands/investigate-incident.md

- name: postmortem
  kind: command
  triggers: { always: true }
  extracts_from: ai/runs/<run>/incident.md + reviews/hypotheses.json + ai/runtime/deploys.md + ai/runtime/slos.md
  sections: [premise, when_to_use, inputs, facts, document, proofs, action_items, seeded_defect, update, validate, output, hard_rules, related]
  fallback: commands/postmortem.md

- name: telemetry-config-scan
  kind: skill
  triggers:
    metrics_lib_detected: true
    OR_grep_evidence: "otelcol|opentelemetry-collector|grafana/(loki|promtail|alloy)|loki\\.(process|write|source)|pipeline_stages:|limits_config:|kind:\\s*(ServiceMonitor|PodMonitor)|\"panels\"\\s*:|^scrape_configs:"
  extracts_from: _extracted-codebase.md § Observability (collector, shipper and Loki configs, chart values and pins, Prometheus CR selectors, dashboards)
  fallback: skills/telemetry-config-scan/SKILL.md
```
