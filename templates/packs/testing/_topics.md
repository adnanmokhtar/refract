# Testing pack: topic specs (AUTHOR mode)

Every fallback is the live source: the pages are short, and a second copy drifted.

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

```yaml
- name: test-craft
  kind: lens
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests + § Modules + _extracted-idioms.md (base classes, to know what is mockable)
  sections: [stop_when, before_writing, cases, shape, the_same_result_every_time, data, before_you_say_done, output]
  fallback: lenses/test-craft.md
  cite_evidence: strict

- name: test-reviewer
  kind: agent
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests + sample tests
  sections: [contract, read, ask, strength, what_kills_a_finding, verdict, output, boundary]
  fallback: agents/test-reviewer.md

- name: tdd-orchestrator
  kind: agent
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests
  sections: [contract, before_the_first_cycle, one_cycle, broken_order, helpers, output]
  fallback: agents/tdd-orchestrator.md

- name: test-strategy
  kind: pattern
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests + § Modules
  sections: [which_level, what_to_test, keep_it_honest, starting_from_nothing]
  mirror_existing: true
  fallback: ai-patterns/test-strategy.md

- name: test-doubles
  kind: pattern
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests (mock lib detected) + sample tests
  sections: [overview, mock_vs_stub_vs_fake, project_mock_lib, when_to_use_each, examples, pitfalls]
  mirror_existing: true
  fallback: ai-patterns/test-doubles.md

- name: testing-principles
  kind: rule
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests + dynamic/feedback-learned.md
  sections: [project_specific_first, must, must_not]
  mirror_existing: true
  fallback: rules/testing-principles.md

- name: add-test
  kind: command
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests
  sections: [read_before_writing, write, prove_each_file, report]
  fallback: commands/add-test.md

- name: flaky-test-hunt
  kind: command
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md (CI logs path if known)
  sections: [start, how_many_runs, run_and_compare, cause_then_every_place_it_appears, record_and_report]
  fallback: commands/flaky-test-hunt.md

- name: tdd
  kind: command
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests (runner + assertion style)
  sections: [understand, dispatch, surface]
  dispatches: tdd-orchestrator
  fallback: commands/tdd.md

- name: run-tests
  kind: command
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests (runner + per-scope test commands)
  sections: [scope, run, report, record]
  fallback: commands/run-tests.md

- name: coverage-gap
  kind: skill
  triggers: { test_framework_detected: true }
  fallback: skills/coverage-gap/SKILL.md

- name: contract-test
  kind: skill
  triggers: { api_surface_detected: true, AND: { test_framework_detected: true } }
  fallback: skills/contract-test/SKILL.md

- name: mutation-probe
  kind: skill
  triggers: { test_framework_detected: true }
  fallback: skills/mutation-probe/SKILL.md

- name: property-invariants
  kind: skill
  triggers: { test_framework_detected: true }
  fallback: skills/property-invariants/SKILL.md

- name: test-factories
  kind: skill
  triggers: { test_framework_detected: true }
  fallback: skills/test-factories/SKILL.md

- name: assertion-strength-scan
  kind: skill
  triggers: { test_framework_detected: true }   # a repo with no test files reports every class N/A
  fallback: skills/assertion-strength-scan/SKILL.md

- name: suite-execution-scan
  kind: skill
  triggers: { test_framework_detected: true }   # CI and coverage config are read even when one runner is absent
  fallback: skills/suite-execution-scan/SKILL.md

- name: flake-source-scan
  kind: skill
  triggers: { test_framework_detected: true }   # the static half; /flaky-test-hunt is the runtime harness
  fallback: skills/flake-source-scan/SKILL.md

- name: test-double-scan
  kind: skill
  triggers: { test_framework_detected: true }   # §5-§6 read shipped code too; a repo with no doubles reports N/A
  fallback: skills/test-double-scan/SKILL.md

- name: characterize
  kind: skill
  triggers: { test_framework_detected: true }   # P5 of /add-feature and the first step of /refactor, /optimize, /upgrade-dep, /migrate
  fallback: skills/characterize/SKILL.md

- name: test-audit
  kind: command
  triggers: { test_framework_detected: true }
  extracts_from: _extracted-codebase.md § Tests (runners AND VERSIONS from the lockfile: four verdicts change with the major) + the CI files that invoke them + the risk surfaces (auth, tenant, money, webhook modules)
  sections: [scope_and_readers, does_each_test_run_and_can_it, each_test_file, each_shipped_file, refute_then_name_every_class, report]
  fallback: commands/test-audit.md

- name: test-fix
  kind: command
  triggers: { test_framework_detected: true }
  fallback: commands/test-fix.md

- name: walk-scenarios
  kind: command
  triggers: { test_framework_detected: true }
  extracts_from: ai/business-flows.md + _extracted-codebase.md § Modules (entry points, status columns, side effects)
  sections: [find_the_flow, write_the_cases, walk_each_case, write_the_sheet_and_report]
  fallback: commands/walk-scenarios.md
```
