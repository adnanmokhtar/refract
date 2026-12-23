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

- **agents:** the author is the delivery pack's `test-engineer`, which reads this pack's `lenses/test-craft.md` (copied in every mode).
- **commands:** write, run, judge. `test-fix`, `flaky-test-hunt`, `tdd` and `walk-scenarios` come with standard mode. `/test-audit` carries every class on
  its own page, so a minimal install still looks for all of them.
- **skills:** what no test runs, what cannot fail, what never runs. `characterize` because `/refactor`, `/optimize`, `/upgrade-dep`, `/migrate` and
  `/add-feature` call it first.
