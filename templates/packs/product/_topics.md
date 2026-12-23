# Product pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`. Every `fallback:` is the source file itself. `requirements-reviewer` belongs to the delivery pack; this pack calls it and ships no copy.

```yaml
- name: product-strategist
  kind: agent
  triggers: { always: true }
  extracts_from: ai/project-goals.md + ai/users-and-personas.md + ai/business-model.md + _extracted-codebase.md § Modules (what exists today)
  sections: [persona, stop_when, read_first, work, output]
  mirror_existing: true
  fallback: agents/product-strategist.md
  cite_evidence: strict

- name: user-research-synthesizer
  kind: agent
  triggers: { business_domain_detected: true }
  extracts_from: ai/users-and-personas.md (prior claims to test against) + ai/product/research/ if present
  sections: [persona, stop_when, read_first, work, output]
  mirror_existing: true
  fallback: agents/user-research-synthesizer.md

- name: scope-arbiter
  kind: agent
  triggers: { always: true }
  extracts_from: ai/roadmap.md + ai/status.md (the candidate scope) + ai/project-goals.md (the rubric)
  sections: [persona, stop_when, read_first, the_test, work, output]
  mirror_existing: true
  fallback: agents/scope-arbiter.md

- name: problem-framing
  kind: pattern
  triggers: { always: true }
  extracts_from: ai/project-goals.md + ai/users-and-personas.md + ai/competitive-context.md
  sections: [hard_rule, does_it_name_a_feature, evidence, doing_nothing, two_numbers, mistakes]
  mirror_existing: true
  fallback: ai-patterns/problem-framing.md
  cite_evidence: strict

- name: acceptance-criteria
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules (existing surfaces + their states) + ai/conventions.md (how criteria are written here)
  sections: [hard_rule, four_tests, what_to_write_instead, eight_cells, example, mistakes]
  mirror_existing: true
  fallback: ai-patterns/acceptance-criteria.md
  cite_evidence: strict

- name: research-synthesis
  kind: pattern
  triggers: { business_domain_detected: true }
  extracts_from: ai/users-and-personas.md + ai/product/research/ if present
  sections: [hard_rule, list_it_before_you_look_for_themes, three_levels, a_whole_finding, mistakes]
  mirror_existing: true
  fallback: ai-patterns/research-synthesis.md

- name: opportunity-sizing
  kind: pattern
  triggers: { business_domain_detected: true }
  extracts_from: ai/business-model.md + ai/project-goals.md (the metric a sizing is denominated in)
  sections: [hard_rule, the_sum, example, mistakes]
  mirror_existing: true
  fallback: ai-patterns/opportunity-sizing.md

- name: product-principles
  kind: rule
  triggers: { always: true }
  extracts_from: ai/conventions.md + ai/business-domain.md + dynamic/feedback-learned.md
  sections: [project_specific_first, hard_rule, must, must_not]
  mirror_existing: true
  fallback: rules/product-principles.md

- name: frame-problem
  kind: command
  triggers: { always: true }
  extracts_from: ai/project-goals.md + ai/users-and-personas.md + ai/competitive-context.md
  sections: [ask_once, read, write_the_brief, output]
  dispatches: product-strategist
  fallback: commands/frame-problem.md

- name: audit-requirements
  kind: command
  triggers: { always: true }
  extracts_from: ai/business-domain.md (vocabulary) + ai/conventions.md (how criteria are written here) + _extracted-codebase.md § Modules (the surfaces --repo joins) + ai/product/ (success files, tracking plan)
  sections: [scope, questions, refute, report]
  dispatches: requirements-reviewer
  fallback: commands/audit-requirements.md

- name: product-fix
  kind: command
  triggers: { always: true }
  fallback: commands/product-fix.md

- name: synthesize-research
  kind: command
  triggers: { business_domain_detected: true }
  extracts_from: ai/users-and-personas.md + ai/product/research/ if present
  sections: [settle_first, work_through_it, save, output]
  dispatches: user-research-synthesizer
  fallback: commands/synthesize-research.md

- name: define-success
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Observability (what can be measured today) + ai/project-goals.md
  sections: [ask_and_read, write_five_things, save, readout_slug, output]
  fallback: commands/define-success.md

- name: triage-support
  kind: command
  triggers: { always: true }
  extracts_from: ai/business-flows.md + ai/core/glossary.md (the product's own words for screens and settings) + _extracted-codebase.md § Modules (routes and screens)
  sections: [read_the_message, find_the_feature, name_the_kind, draft_and_file, output]
  fallback: commands/triage-support.md

- name: to-questionnaire
  kind: command
  triggers: { always: true }
  extracts_from: ai/core/glossary.md (the recipient's vocabulary) + ai/product/briefs/ + ai/product/assumptions.md (the ranked unknowns worth sending) + ai/decisions/ (questions already settled)
  sections: [settle_first, collect, write_the_questions, output]
  fallback: commands/to-questionnaire.md

- name: acceptance-criteria-check
  kind: skill
  triggers: { always: true }
  fallback: skills/acceptance-criteria-check/SKILL.md

- name: evidence-trace
  kind: skill
  triggers: { always: true }
  fallback: skills/evidence-trace/SKILL.md

- name: assumption-ledger
  kind: skill
  triggers: { always: true }
  fallback: skills/assumption-ledger/SKILL.md

- name: launch-readiness
  kind: skill
  triggers: { always: true }
  fallback: skills/launch-readiness/SKILL.md

- name: feature-surface-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/feature-surface-scan/SKILL.md

- name: tracking-plan-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/tracking-plan-scan/SKILL.md

- name: entitlement-consistency-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/entitlement-consistency-scan/SKILL.md
```
