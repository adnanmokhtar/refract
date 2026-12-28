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
- Left out on purpose: whatever needs a running product with routes, events and plans, a success file, sources, or raw research. In a minimal install `/audit-requirements --repo` still reads every file with its own questions; a check whose script is missing prints `not run (skill not installed)`, which gives `GO-UNVERIFIED` at best, never clean.

**When you edit this list:** a command that waits for an agent or skill needs that agent or skill here too.
