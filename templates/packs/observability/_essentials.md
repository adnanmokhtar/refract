---
track: observability
purpose: Logging, metrics, tracing, and incident response wiring.
essentials:
  agents: [observability-reviewer, telemetry-architect]
  commands: [add-telemetry, obs-audit, obs-fix]
  skills: [log-signal-scan, trace-propagation-scan, metric-hygiene-scan, error-tracking-scan, alert-rule-lint, slo-rule-scan, telemetry-config-scan, alert-audit, synthetic-monitoring]
  rules: [observability-principles]
  ai-patterns: [structured-logging]
---

# Observability: the minimal set

Copied by `/setup-project --minimal`; standard mode copies the whole pack.

- **Agents:** `observability-reviewer` judges the detectors' rows; `/add-telemetry` dispatches `telemetry-architect`.
- **Commands:** `add-telemetry` adds signals, `obs-audit` finds what is wrong, `obs-fix` closes it.
- **Skills:** everything `/obs-audit` can open. `slo-rule-scan` needs `alert-rule-lint` beside it (`burn-check.py` imports `rule-inventory.py`). `slo-audit` is standard only: its row then prints `not run (detector absent)`.
- **Pattern:** `structured-logging` holds the table of which argument each logger keeps, which `log-signal-scan` §2 fixes against. The others install on their signals.

Which pack owns what: `STACK.md`.
