---
track: testing
purpose: Test design, authoring, and coverage analysis across the codebase.
essentials:
  agents: [test-reviewer]
  commands: [add-test, run-tests, test-audit]
  skills: [coverage-gap, assertion-strength-scan, suite-execution-scan, characterize]
  rules: [testing-principles]
  ai-patterns: [test-strategy]
---

# Testing: essentials manifest

`/setup-project --minimal` copies only the files above; standard mode copies the whole pack.

- The author is the delivery pack's `test-engineer`, which reads this pack's `lenses/test-craft.md` (copied in every mode).
- `/test-audit` works alone: its page holds the question for every class.
- `characterize` is here because `/refactor`, `/optimize`, `/upgrade-dep`, `/migrate` and `/add-feature` call it first.
