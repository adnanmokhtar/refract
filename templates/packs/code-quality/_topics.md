# Code-quality pack — topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

```yaml
- name: code-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + § "Anti-patterns" + _extracted-idioms.md (all base classes)
  sections: [persona, review_methodology, project_conventions_to_enforce, anti_patterns_to_flag, output_format]
  fallback: _examples/code-reviewer.md
  cite_evidence: strict

- name: refactorer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + _extracted-idioms.md
  sections: [persona, contract, before_the_first_edit, new_symbol_rule, safe_refactors, how, done_only_when, output]
  fallback: agents/refactorer.md   # source-as-fallback

- name: dead-code-finder
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules + recent activity (deletions)
  sections: [persona, contract, start_from, what_you_decide, output, not_yours]
  fallback: agents/dead-code-finder.md   # source-as-fallback

- name: dependency-auditor
  kind: agent
  triggers: { package_manager_detected: true }
  extracts_from: _extracted-codebase.md § Stack (deps) + lockfile age
  sections: [persona, contract, seven_dimensions, what_you_judge, output, not_yours]
  fallback: agents/dependency-auditor.md   # source-as-fallback

- name: error-detective
  kind: agent
  triggers: { logger_lib_detected: true }
  extracts_from: _extracted-codebase.md § Observability + sample error logs if accessible
  sections: [persona, contract, method, output, not_yours]
  fallback: agents/error-detective.md   # source-as-fallback

- name: legacy-modernizer
  kind: agent
  # Age is not a trigger: in 2026 `codebase_age_above_2y` fires on nearly every repo, which is how
  # an agent ends up installed everywhere and dispatched nowhere. The trigger is migration INTENT
  # or a shape the codebase cannot leave in one commit.
  triggers: { framework_major_version_lag: true, OR: { migration_intent_detected: true, monorepo_extraction_planned: true } }
  extracts_from: _extracted-codebase.md § Conventions + § "Anti-patterns"
  sections: [persona, contract, start_only_with_a_measured_reason, pick_the_shape, for_each_piece, output, not_yours]
  fallback: agents/legacy-modernizer.md   # source-as-fallback

- name: monorepo-architect
  kind: agent
  triggers: { repo_shape: monorepo }
  extracts_from: _extracted-codebase.md § "Repository shape" (apps + libs)
  sections: [persona, contract, what_you_check, output, not_yours]
  fallback: agents/monorepo-architect.md   # source-as-fallback

- name: quality-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + § "Anti-patterns" + dynamic/feedback-learned.md
  sections: [project_specific_first, naming_rules, file_size_guidance, function_complexity, comment_discipline, todo_handling]
  mirror_existing: true
  fallback: _examples/quality-principles.md

- name: engineering-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + ai/architecture.md
  sections: [project_specific_first, solid, clean_code, separation_of_concerns, dependency_direction]
  mirror_existing: true
  fallback: rules/engineering-principles.md
  note: "Ships as a peer governance rule alongside quality-principles (both always-on). Phase 4.6 apply-pack-adaptation has a dedicated special case for it."

# On-demand depth. These exist because engineering-principles.md was carrying ~770 tokens of
# placement/AI-change reasoning in EVERY session's context — material a reader needs when they are
# placing code or landing a model-authored change, not on every prompt. The rule keeps the
# invariants; these carry the judgement. The source IS the fallback: both files are
# stack-agnostic prose with nothing to abridge and no extraction signal to wait for.
- name: module-boundaries
  kind: pattern
  triggers: { module_per_feature_layout: true, OR: { layered_backend_detected: true } }
  extracts_from: _extracted-codebase.md § Modules + _extracted-idioms.md § Layers + ai/architecture.md
  sections: [context, where_a_feature_lives, the_shared_test, layer_direction, enforcement]
  mirror_existing: true
  fallback: ai-patterns/module-boundaries.md

- name: ai-assisted-change
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + ai/conventions.md (what the agent keeps drifting from)
  sections: [context, comprehension_gate, conventions_problem, verifying_agent_reports, capturing_corrections]
  fallback: ai-patterns/ai-assisted-change.md

- name: review-changes
  kind: command
  triggers: { vcs_detected: true }
  fallback: _examples/review-changes.md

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
  sections: [premise, dispatch, when_this_pack_leads, boundary]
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
  sections: [run_it, when_it_is_a_finding, the_classes, prove_it, output]
  fallback: skills/architectural-diagnosis/SKILL.md   # source-as-fallback
  cite_evidence: strict

- name: refactoring-sweep
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-idioms.md (project's refactoring conventions)
  sections: [the_10_closure_verbs, procedure, hard_rules, when_it_goes_wrong]
  fallback: skills/refactoring-sweep/SKILL.md
  cite_evidence: strict

# Universal safety skills (COPY-mode — verbatim, not authored-from-extraction). Wired as the
# pre-sweep coverage gate + post-sweep boot-check in /optimize + /audit (#9/#11).
- name: test-shield
  kind: skill
  triggers: { always: true }
  fallback: skills/test-shield/SKILL.md   # source-as-fallback
  sections: [steps, without_the_testing_pack, report]

- name: smoke-verify
  kind: skill
  triggers: { always: true }
  fallback: skills/smoke-verify/SKILL.md   # source-as-fallback
  sections: [pick_the_check, run_it, decide]

# Comprehension gate (COPY-mode — verbatim). Dispatched by /pre-commit (generate + validate)
# and /review-changes (validate). Mechanizes engineering-principles § AI-assisted development:
# "if you can't explain the code, it isn't yours."
- name: change-brief
  kind: skill
  triggers: { always: true }
  fallback: skills/change-brief/SKILL.md   # source-as-fallback
  sections: [needed_when, the_five_fields, mode_a, mode_b]

# Correctness detectors (COPY-mode — verbatim; the source IS the fallback, as the security and database
# detectors do, so a regenerated stub can never drift from the detector it mirrors).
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
  sections: [scope_and_who_reads, the_questions, try_to_refute, report]
  fallback: commands/quality-audit.md   # source-as-fallback; the class questions on the page are the contract

- name: quality-fix
  kind: command
  triggers: { always: true }
  fallback: commands/quality-fix.md   # source-as-fallback
```
