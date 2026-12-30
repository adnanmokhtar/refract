# Delivery pack: topic specs (AUTHOR mode)

Schema: `~/.claude/templates/packs/backend/_topics.md`. Every `fallback:` names the shipped source: these files are a contract between each other, so they are delivered as they are.

```yaml
- name: add-feature
  kind: command
  triggers: { always: true }
  extracts_from: none; the run contract is project-independent (templates/snippets/run-ledger.md)
  sections: [one_file_per_feature, size_then_sensitivity, understand, plan_and_build, one_review, close, output]
  dispatches: product-analyst, requirements-reviewer, architect, architecture-reviewer, test-engineer, plan-critic, implementer, verifier
  fallback: commands/add-feature.md

- name: product-analyst
  kind: agent
  triggers: { always: true }
  extracts_from: ai/business-domain.md + ai/users-and-personas.md (vocabulary the requirements must use)
  sections: [contract, how_to_work, p1_requirements_md_at_most_150_lines, p2_impact, output, boundary]
  fallback: agents/product-analyst.md

- name: requirements-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: ai/business-domain.md (vocabulary) + _extracted-codebase.md § Modules (surfaces requirements land on)
  sections: [contract, judge, output, boundary]
  fallback: agents/requirements-reviewer.md

- name: architect
  kind: agent
  triggers: { always: true }
  extracts_from: ai/architecture.md + ai/modules.md + ai/_decision-index.md
  sections: [contract, rules_of_the_design, step_1_constraints_first, step_2_design_md_at_most_250, step_3_quality_attributes_md, step_4_threat_model_md, step_5_adr, p5_freeze, output, boundary]
  fallback: agents/architect.md

- name: architecture-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: ai/architecture.md + ai/modules.md
  sections: [contract, mode_design, mode_conformance, before_you_report, output, boundary]
  fallback: agents/architecture-reviewer.md

- name: performance-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: ai/stack.md + the lens files its brief names (.claude/lenses/<x>.md)
  sections: [contract, ask_of_every_file, judge, output, boundary, lenses]
  fallback: agents/performance-reviewer.md

- name: app-tester
  kind: agent
  triggers: { always: true }
  extracts_from: how the project starts its app (`app` in .claude/testing.json, ai/stack.md), its roles and languages
  sections: [contract, 1_write_the_walk_before_opening_anything, 2_walk_it, 3_then_play_two_or_three_minutes, 4_before_you_tell_it, output, boundary]
  fallback: agents/app-tester.md

- name: operability-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: the lens files its brief names (.claude/lenses/<x>.md)
  sections: [contract, judge, output, boundary, lenses]
  fallback: agents/operability-reviewer.md   # Phase 6 roster shell; reads lenses, dispatches no detector yet

- name: test-engineer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Tests (runner, layout, helpers)
  sections: [contract, what_a_test_is, in_a_run, outside_a_run, output, never, boundary, lenses]
  fallback: agents/test-engineer.md

- name: plan-critic
  kind: agent
  triggers: { always: true }
  extracts_from: ai/project-goals.md (the scope rubric)
  sections: [contract, how_to_judge, at_p2, at_p5, output, boundary]
  fallback: agents/plan-critic.md

- name: implementer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-idioms.md (sibling shapes the lane skills mirror)
  sections: [contract, how_to_work, stop, boundary]
  fallback: agents/implementer.md

- name: feature-requirements
  kind: skill
  triggers: { always: true }
  extracts_from: none; the questions are project-independent
  sections: [read, risk, criteria, tests, output]
  fallback: skills/feature-requirements/SKILL.md

- name: lane-backend
  kind: skill
  triggers: { primary_framework_detected: true }
  extracts_from: _extracted-idioms.md § backend (controller / service / repository shapes)
  sections: [prior_art_gate, phase_1_signals, phase_2_signal_reads_and_binding_constraints, phase_3_retrieve, phase_4_generate, phase_5_update, phase_6_validate, hard_rules]
  fallback: skills/lane-backend/SKILL.md

- name: lane-frontend
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § frontend (page / component / wrapper shapes)
  sections: [phase_1_understand, phase_2_design_slice, phase_3_retrieve, phase_4_generate, phase_5_update, phase_6_validate, hard_rules]
  fallback: skills/lane-frontend/SKILL.md

- name: lane-mobile
  kind: skill
  triggers: { mobile_framework_detected: true }
  extracts_from: _extracted-idioms.md § mobile (screen / navigation / offline shapes)
  sections: [phase_1_understand, phase_2_design_slice, phase_3_retrieve, phase_4_generate, phase_5_update, phase_6_validate, hard_rules]
  fallback: skills/lane-mobile/SKILL.md
```
