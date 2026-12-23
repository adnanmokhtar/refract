---
track: distributed-systems
purpose: Design and review patterns for resilient multi-service architectures.
essentials:
  agents: [resilience-reviewer]
  commands: [design-system, ds-audit, ds-fix]
  skills: [messaging-scan, dual-write-scan]
  rules: [distributed-principles]
  ai-patterns: [idempotency]
---

# Distributed systems: the minimal set

Copied by `/setup-project --minimal`; standard mode copies the whole pack.

- **Commands:** `design-system` before a boundary moves, `ds-audit` finds what is wrong, `ds-fix` closes it. `ds-audit` holds every class as a question, so it looks at all of them here too; a class whose proof needs a detector that is not installed stays Unconfirmed.
- **Skills:** the two for work lost or done twice. `messaging-scan` carries `ds-inventory.py`, which `retry-deadline-scan` also reads. The other detectors install on their signals.
- **Agent:** `resilience-reviewer` judges the detectors' rows. Workflow and event-contract rows go to `@verifier` when their own reviewers are not installed.
- **Pattern:** `idempotency`; the others install on their signals.
