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

`/setup-project --minimal` copies the files above; standard mode copies the whole pack.

- `quality-audit` works alone: its page holds the question for every class. The five detector skills it opens for proof come with standard. `quality-fix` is **not** minimal: it edits source and needs every detector page behind its findings.
- `dead-code-scan` and `architectural-diagnosis` are here because `/optimize` Phase 0 needs them; `test-shield` and `smoke-verify` are the pair the sweeps run before and after a change that must keep behaviour.
- Both rules ship together: a minimal install without `engineering-principles` has no governance layer.
