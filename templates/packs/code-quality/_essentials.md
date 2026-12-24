---
track: code-quality
purpose: General code review, refactoring, and pre-commit health gates.
essentials:
  agents: [code-reviewer, refactorer]
  commands: [pre-commit, check-health, quality-audit]
  skills: [dead-code-scan, architectural-diagnosis, refactoring-sweep, test-shield, smoke-verify, change-brief]
  rules: [quality-principles, engineering-principles]
  ai-patterns: []
---

# Code-quality: essentials manifest

Files listed above are the minimal subset copied when `/setup-project --minimal` is used. Standard mode copies the entire pack; minimal mode copies only essentials.

Rationale per category (one line each):
- agents: code-reviewer is the daily reviewer; refactorer covers the most common follow-up action.
- commands: pre-commit is the per-change check; check-health is the periodic one; quality-audit is the read-only audit whose verdict check-health shows. `/quality-fix` is **not** minimal: it edits source and needs every detector page behind its findings.
- skills: `/quality-audit` asks its class questions from its own page, so a minimal install can run it; the five detector pages it opens for proof (`error-handling-scan`, `type-safety-scan`, `correctness-smell-scan`, `suppression-scan`, `duplication-scan`) come with **standard**. dead-code-scan and architectural-diagnosis are minimal because `/optimize` Phase 0 needs them. test-shield and smoke-verify are the pair the sweeps run before and after a change that must keep behaviour. change-brief is the check that the author can explain the change.
- rules: quality-principles is the per-change discipline; engineering-principles is the project governance layer (both ship together: minimal install is incomplete without governance).
- ai-patterns: none. `module-boundaries` and `ai-assisted-change` are read on demand and come with standard.
