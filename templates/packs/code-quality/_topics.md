# Code-quality pack — topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

```yaml
- name: code-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + § "Anti-patterns" + _extracted-idioms.md (all base classes)
  sections: [contract, lens_mode, read, diagnose, ask, prove_then_refute, output_format, lenses]
  fallback: _examples/code-reviewer.md
  cite_evidence: strict

- name: refactorer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + _extracted-idioms.md
  sections: [contract, limits, safe_refactors, done_only_when_both_hold, output]
  fallback: agents/refactorer.md   # source-as-fallback

- name: dead-code-finder
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules + recent activity (deletions)
  sections: [contract, what_decides_an_item, output]
  fallback: agents/dead-code-finder.md   # source-as-fallback

- name: dependency-auditor
  kind: agent
  triggers: { package_manager_detected: true }
  extracts_from: _extracted-codebase.md § Stack (deps) + lockfile age
  sections: [contract, seven_dimensions, output]
  fallback: agents/dependency-auditor.md   # source-as-fallback

- name: error-detective
  kind: agent
  triggers: { logger_lib_detected: true }
  extracts_from: _extracted-codebase.md § Observability + sample error logs if accessible
  sections: [contract, what_gets_missed, output]
  fallback: agents/error-detective.md   # source-as-fallback

- name: legacy-modernizer
  kind: agent
  # Age is not a trigger: it fires on nearly every repo. The trigger is migration INTENT.
  triggers: { framework_major_version_lag: true, OR: { migration_intent_detected: true, monorepo_extraction_planned: true } }
  extracts_from: _extracted-codebase.md § Conventions + § "Anti-patterns"
  sections: [contract, limits, the_shape_and_the_steps, output]
  fallback: agents/legacy-modernizer.md   # source-as-fallback

- name: monorepo-architect
  kind: agent
  triggers: { repo_shape: monorepo }
  extracts_from: _extracted-codebase.md § "Repository shape" (apps + libs)
  sections: [contract, what_gets_missed, output]
  fallback: agents/monorepo-architect.md   # source-as-fallback

- name: quality-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + § "Anti-patterns" + dynamic/feedback-learned.md
  sections: [must, must_not, should]
  mirror_existing: true
  fallback: rules/quality-principles.md   # source-as-fallback

- name: engineering-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + ai/architecture.md
  sections: [structure_and_module_boundaries, layered_architecture, feature_development, ai_assisted_development, change_control, consistency]
  mirror_existing: true
  fallback: rules/engineering-principles.md
  note: "Ships as a peer governance rule alongside quality-principles (both always-on). Phase 4.6 apply-pack-adaptation has a dedicated special case for it."

# On-demand depth for engineering-principles.md, which loads in every session. The source IS the fallback.
- name: module-boundaries
  kind: pattern
  triggers: { module_per_feature_layout: true, OR: { layered_backend_detected: true } }
  extracts_from: _extracted-codebase.md § Modules + _extracted-idioms.md § Layers + ai/architecture.md
  sections: [where_a_feature_lives, layer_direction, enforcement]
  mirror_existing: true
  fallback: ai-patterns/module-boundaries.md

- name: ai-assisted-change
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + ai/conventions.md (what the agent keeps drifting from)
  sections: [the_comprehension_gate, the_conventions_problem, verifying_agent_reports, capturing_corrections]
  fallback: ai-patterns/ai-assisted-change.md

- name: review-changes
  kind: command
  triggers: { vcs_detected: true }
  fallback: commands/review-changes.md   # source-as-fallback

- name: pre-commit
  kind: command
  triggers: { vcs_detected: true }
  fallback: commands/pre-commit.md   # source-as-fallback

- name: check-health
  kind: command
  triggers: { always: true }
  fallback: commands/check-health.md   # source-as-fallback

- name: simplify
  kind: command
  triggers: { always: true }
  fallback: commands/simplify.md   # source-as-fallback

- name: refactor
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-idioms.md (shared helpers + exported surface) + _extracted-codebase.md § Modules
  fallback: commands/refactor.md   # source-as-fallback
  overlay_of: commands/refactor.md

- name: find-module
  kind: command
  triggers: { module_per_feature_layout: true }
  fallback: commands/find-module.md   # source-as-fallback

- name: dead-code-scan
  kind: skill
  triggers: { always: true }   # every codebase accrues code nothing reaches; a stack with no reachability tool reports NO LANE
  fallback: skills/dead-code-scan/SKILL.md

- name: debt-ledger
  kind: skill
  triggers: { vcs_detected: true }
  fallback: skills/debt-ledger/SKILL.md   # source-as-fallback

- name: architectural-diagnosis
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Repository shape" + _extracted-idioms.md § Layers + § Modules + ai/architecture.md
  sections: [classes, prove_it, output]
  fallback: skills/architectural-diagnosis/SKILL.md   # source-as-fallback
  cite_evidence: strict

- name: refactoring-sweep
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-idioms.md (project's refactoring conventions)
  sections: [the_10_closure_verbs, procedure, hard_rules, when_it_goes_wrong]
  fallback: skills/refactoring-sweep/SKILL.md
  cite_evidence: strict

# COPY-mode (verbatim): what the sweeps run before and after, the comprehension gate, the detectors.
- name: test-shield
  kind: skill
  triggers: { always: true }
  fallback: skills/test-shield/SKILL.md   # source-as-fallback

- name: smoke-verify
  kind: skill
  triggers: { always: true }
  fallback: skills/smoke-verify/SKILL.md   # source-as-fallback
  sections: [one_of_three_always_reported]

- name: change-brief
  kind: skill
  triggers: { always: true }
  fallback: skills/change-brief/SKILL.md   # source-as-fallback
  sections: [the_five_fields, mode_a, mode_b]

- name: error-handling-scan
  kind: skill
  triggers: { always: true }   # every codebase has an unhappy path; a stack with no lane reports its classes N/A
  fallback: skills/error-handling-scan/SKILL.md

- name: type-safety-scan
  kind: skill
  triggers: { always: true }   # every codebase has a boundary; an untyped stack reports the cast classes by grep only
  fallback: skills/type-safety-scan/SKILL.md

- name: correctness-smell-scan
  kind: skill
  triggers: { always: true }   # every codebase compares, rounds, switches and reads a clock; a stack with no lane runs the greps and reports partial
  fallback: skills/correctness-smell-scan/SKILL.md

- name: suppression-scan
  kind: skill
  triggers: { always: true }   # a repo with no analyzer and no directive prints its three classes N/A with that reason
  fallback: skills/suppression-scan/SKILL.md

- name: duplication-scan
  kind: skill
  triggers: { vcs_detected: true }   # the divergence and new-clone lanes read git history; without it §1b and §3 are N/A and the rest runs
  fallback: skills/duplication-scan/SKILL.md

- name: quality-audit
  kind: command
  triggers: { always: true }   # every codebase has handlers, boundaries and logic; a stack with no analyzer lane runs the greps and reports partial
  extracts_from: _extracted-codebase.md § Stack (language, runtime AND analyzer versions from the lockfile — verdicts change with the major) + the lint and typecheck steps CI runs + the risk surfaces (auth, tenant, money, webhook modules)
  sections: [three_passes, the_questions, try_to_refute_each, report]
  fallback: commands/quality-audit.md   # source-as-fallback; the class questions on the page are the contract

- name: quality-fix
  kind: command
  triggers: { always: true }
  fallback: commands/quality-fix.md   # source-as-fallback
```
