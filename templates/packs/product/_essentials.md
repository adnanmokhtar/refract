---
track: product
purpose: Decide what to build and why, and check that what shipped is finished and judgeable — evidence-labelled framing, falsifiable requirements, honest synthesis, half-built-feature, tracking-plan and entitlement detectors, and a launch-readiness scorecard.
essentials:
  agents: [product-strategist]
  commands: [audit-requirements, frame-problem]
  skills: [acceptance-criteria-check]
  rules: [product-principles]
  ai-patterns: [acceptance-criteria, problem-framing]
---

# Product: essentials

What `/setup-project --minimal` copies; standard mode copies the whole pack.

- `/audit-requirements` and `/frame-problem` are the two that work with nothing prepared. `--spec` also needs `@requirements-reviewer`: the delivery pack owns it, is always installed, and this pack ships no copy.
- `product-strategist` writes the brief that a spec is checked against.
- `acceptance-criteria-check` is the one skill that needs only the spec.
- The two patterns and the rule back them.

Left out of minimal on purpose: `feature-surface-scan`, `tracking-plan-scan`, `entitlement-consistency-scan` (they need a running product with routes, events and plans), `launch-readiness` (a success file), `evidence-trace` and `assumption-ledger` (sources, a stated goal), `user-research-synthesizer` and `scope-arbiter` (raw material; a metric and a capacity), and the other commands. In a minimal install `/audit-requirements --repo` still reads every file with its own questions; a check whose script is missing prints `not run (skill not installed)`, which gives `GO-UNVERIFIED` at best, never clean.

**When you edit this list:** a command that waits for an agent or skill needs that agent or skill here too.
