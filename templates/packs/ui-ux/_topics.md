# UI/UX pack — topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

```yaml
- name: design-system-architect
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md § Stack (UI lib + design tokens dir if any) + sample components
  sections: [read_first, rules, a_primitive_ships_with_all_of_this, method, output, boundary]
  fallback: agents/design-system-architect.md
  cite_evidence: strict

- name: design-system-guardian
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (component dir + design tokens)
  sections: [read_first, the_decision_ledger_before_the_audit, what_to_look_for, output, boundary]
  fallback: agents/design-system-guardian.md

- name: theme-specialist
  kind: agent
  triggers: { multi_theme_signal_detected: true }
  extracts_from: _extracted-codebase.md (theme dir / variants) + ai/patterns/theme.md if exists
  sections: [read_first, auditor, builder, boundary]
  fallback: agents/theme-specialist.md

- name: ux-reviewer
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-business.md § "Target users" + _extracted-codebase.md § "API surface"
  sections: [contract, procedure, the_criteria_no_detector_decides, usability_questions, gates_you_sign, output, what_to_do_next, lenses, boundary]
  fallback: agents/ux-reviewer.md
  cite_evidence: strict

- name: ux-designer
  kind: agent
  triggers: { OR: { primary_frontend_framework_detected: true, mobile_framework_detected: true } }
  extracts_from: _extracted-idioms.md § Tokens / Wrappers / Surfaces / Voice + ai/users-and-personas.md + the design system's state components (ui-state-scan grep 0d)
  sections: [contract, rules, return_instead_of_guessing, method, ux_md_the_format, output, boundary]
  fallback: agents/ux-designer.md
  cite_evidence: strict

- name: ui-designer
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Tokens / Elevation / Wrappers / Surfaces + sample rendered surfaces
  sections: [rules, halt, method, output]
  fallback: agents/ui-designer.md

- name: creative-director
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-business.md (differentiating promise + goals) + ai/users-and-personas.md (personas) + _extracted-codebase.md § Stack (UI lib + design-token source) + _extracted-idioms.md § Tokens / Surfaces / Voice + sample surfaces
  sections: [read_first, 1_diagnose, 2_three_directions, 3_score_the_direction_rubric, 4_recommend_one, modes, encodability_table, rendered_not_claimed, output]
  fallback: agents/creative-director.md
  cite_evidence: strict

- name: axis-catalog
  kind: pattern
  triggers: { primary_frontend_framework_detected: true }
  fallback: ai-patterns/axis-catalog.md

- name: design-systems
  kind: pattern
  triggers: { primary_frontend_framework_detected: true }
  fallback: ai-patterns/design-systems.md

- name: theming
  kind: pattern
  triggers: { multi_theme_signal_detected: true }
  fallback: ai-patterns/theming.md

- name: dark-mode
  kind: pattern
  triggers: { dark_mode_capability_detected: true }
  fallback: ai-patterns/dark-mode.md

- name: data-visualization
  kind: pattern
  triggers: { chart_lib_detected_OR_dashboard_surface_present: true }
  fallback: ai-patterns/data-visualization.md

- name: direction-vocabulary
  kind: pattern
  triggers: { primary_frontend_framework_detected: true }
  fallback: ai-patterns/direction-vocabulary.md

- name: motion
  kind: pattern
  triggers: { animation_lib_detected_OR_motion_components_present: true }
  fallback: ai-patterns/motion.md

- name: rtl
  kind: pattern
  triggers: { rtl_locale_detected: true }
  extracts_from: _extracted-business.md (constraints — RTL required?) + sample components
  sections: [logical_properties_and_the_four_families_they, mixed_text_the_bug_that_survives_a, what_turns_and_what_does_not, javascript, type_and_formats, testing, forbidden]
  mirror_existing: true
  fallback: ai-patterns/rtl.md

- name: ui-principles
  kind: rule
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md § Conventions (frontend) + _extracted-business.md (personas — affects micro-copy tone)
  sections: [project_specific_first, must, must_not, should, axis_catalog]
  mirror_existing: true
  fallback: rules/ui-principles.md

- name: design-review
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  fallback: commands/design-review.md

- name: redesign
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Wrappers (shared component library) + _extracted-codebase.md § Stack (design-token source + i18n/RTL setup) + _extracted-business.md (personas — affects UX direction)
  sections: [design_principles, phase_1_understand, phase_3_the_system_you_must_speak, phase_4_diagnose_propose_build, phase_4_5_a_canvas_as_the_design, phase_6_prove_it_from_the_picture, output]
  fallback: commands/redesign.md
  cite_evidence: strict

- name: art-direct
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-business.md (differentiating promise + goals) + ai/users-and-personas.md (personas) + _extracted-idioms.md § Tokens / Wrappers / Surfaces / Voice / Breakpoints (existing visual world) + _extracted-codebase.md § Stack (design-token source + i18n/RTL setup)
  sections: [arguments, before_you_start, flow, the_gate, build_checks, studio_lane, rules, output]
  fallback: commands/art-direct.md
  cite_evidence: strict

- name: add-theme-variant
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Tokens / Wrappers / Surfaces (the default theme's token system + full component set) + _extracted-codebase.md § Stack (theme-resolution mechanism + SSR discipline + i18n/RTL setup + the perf rule the new theme must satisfy)
  sections: [arguments, before_the_first_file, flow, gates, output]
  fallback: commands/add-theme-variant.md
  cite_evidence: strict

- name: clone-design
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: none — Stage 1 is project-optional (clones an EXTERNAL reference into a folder; needs no in-repo idioms). Only --adopt reads the project (delegates to /add-theme-variant + /redesign, which carry their own extracts_from).
  sections: [flow, gates, output]
  fallback: commands/clone-design.md
  cite_evidence: strict

- name: grab-site
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: none — project-optional + stack-agnostic (mirrors an EXTERNAL live site into a folder; needs only python3, no in-repo idioms).
  sections: [run, read_what_it_prints, output]
  fallback: commands/grab-site.md
  cite_evidence: strict

- name: ui-crawl
  kind: command
  triggers: { primary_frontend_framework_detected: true, e2e_browser_runner_supported: true }
  extracts_from: _extracted-codebase.md § Stack (test root + package runner) + _extracted-idioms.md § Wrappers (sidebar config + route manifest path) + _extracted-business.md § Auth (test-account selectors)
  sections: [files, 1_inventory, 2_sign_in_and_prove_it, 3_crawl_per_route, 4_rank, output]
  fallback: commands/ui-crawl.md
  cite_evidence: strict

- name: ui-crawl-fix
  kind: command
  triggers: { primary_frontend_framework_detected: true, e2e_browser_runner_supported: true }
  extracts_from: _extracted-idioms.md § Wrappers (FormField / CrudActions / TableActions / BaseModal / sanitize helper / translation builder) + align/rules/align-discipline.md § Per-finding audit
  sections: [what_it_fixes, flow, output]
  fallback: commands/ui-crawl-fix.md
  cite_evidence: strict

- name: enhance-ui
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Wrappers / Tokens (scope-tier detection inputs) + _extracted-codebase.md § Stack (design-token source + i18n/RTL setup)
  sections: [before_you_start, 1_scope_tier_change_it_where_it_lives, 2_clean, 3_improve, 4_check, output]
  fallback: commands/enhance-ui.md
  cite_evidence: strict

- name: ui-sweep
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Tokens / Wrappers / Surfaces / Voice / Breakpoints + _extracted-codebase.md § Stack (route manifest + test runner for screenshots)
  sections: [the_ui_ux_command_map, before_you_start, the_8_detectors, ui_ux_specific_verb_taxonomy, flow, flags, output]
  fallback: commands/ui-sweep.md
  cite_evidence: strict

- name: design-token-audit
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  sections: [the_rule, run, classes, safe_drop_it, the_swap_trap, proof, route_the_fix, output]
  fallback: skills/design-token-audit/SKILL.md

- name: chart-encoding-audit
  kind: skill
  triggers: { chart_lib_detected_OR_dashboard_surface_present: true }
  extracts_from: the project's chart configs + the resolved token layer (whether a data ramp exists separately from the UI accent ramp) + ai-patterns/data-visualization.md (every threshold it cites)
  sections: [the_rule, run, classes, safe_drop_it, proof, owned_elsewhere, output]
  fallback: skills/chart-encoding-audit/SKILL.md

- name: motion-audit
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  sections: [the_rule, run, classes, the_right_level, safe_drop_it, proof, owned_elsewhere_when_installed, output]
  fallback: skills/motion-audit/SKILL.md

- name: a11y-quick-check
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  sections: [lane_a2_the_code, lane_a1_axe_on_one_route, lane_a3_target_size, lane_b_for_a_person, output]
  fallback: skills/a11y-quick-check/SKILL.md

- name: ui-state-scan
  kind: skill
  triggers: { OR: { primary_frontend_framework_detected: true, mobile_framework_detected: true } }
  sections: [the_rule, run, classes, safe_drop_it, proof, owned_elsewhere_when_installed, output]
  fallback: skills/ui-state-scan/SKILL.md

- name: state-matrix
  kind: skill
  triggers: { OR: { primary_frontend_framework_detected: true, mobile_framework_detected: true } }
  sections: [where_it_lives, the_states, the_format, design, lint, output]
  fallback: skills/state-matrix/SKILL.md

- name: design-iterate
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  sections: [inputs, pick_mode, refine_mode]
  fallback: skills/design-iterate/SKILL.md

- name: design-score
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Tokens / Wrappers + commands/redesign.md § Design principles (the rubric — single source, never restated)
  sections: [inputs, procedure, output]
  fallback: skills/design-score/SKILL.md
  cite_evidence: strict

- name: ui-audit
  kind: command
  triggers: { OR: { primary_frontend_framework_detected: true, mobile_framework_detected: true } }
  extracts_from: _extracted-idioms.md § Tokens / Wrappers / Surfaces / Breakpoints / Voice / Context + _extracted-business.md (product context) + .claude/_graph.json (wrapper consumer counts)
  sections: [the_boundary_with_audit, it_decides_instead_of_asking, phase_0_scope, phase_1_look, phase_1_5_score_every_view, phase_2_rank_and_count_what_nobody_looked_at, phase_3_direction, phases_4_to_7_fix, phase_8_verify, phase_9_report]
  fallback: commands/ui-audit.md
  cite_evidence: strict

- name: ui-design-sweep
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Tokens / Wrappers / Surfaces / Voice / Breakpoints + ai-patterns/axis-catalog.md (the per-axis heuristics; ui-principles.md § Axis catalog holds the closed names)
  sections: [needs, the_19_closure_verbs, procedure, output]
  fallback: skills/ui-design-sweep/SKILL.md
  cite_evidence: strict

- name: design-canvas
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Tokens / Surfaces / Voice / Breakpoints (resolved to LITERAL values, chains followed to the end) + the real source of the components each drawn surface uses (anatomy, control heights, icon sizes, state styling) + the app's resolved text direction
  sections: [ask_one_question_first_source, halt_on, procedure, the_usability_floor, the_quality_bar, encodability, output]
  fallback: skills/design-canvas/SKILL.md
  cite_evidence: strict

- name: design-first
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md § Tokens / Surfaces (to run the language-or-composition test, never to answer $SOURCE) + the pack's own command map in commands/ui-sweep.md (canonical; this command fronts it and never restates it as a second source of truth)
  sections: [ask_this_always, run_this_never_ask_it, route, output]
  fallback: commands/design-first.md
  cite_evidence: strict
```
