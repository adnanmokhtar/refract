# Align pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`. Names and paths are roles; the values come from `.claude/_extracted-codebase.md` and `.claude/_extracted-idioms.md`. The inventory falls back `_extracted-idioms.md` → `codebase-profile.md` → `ai/conventions.md`; a missing file is never a halt.

```yaml
# PATTERNS (ai/patterns/<name>.md)

- name: align-ledger
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (PROJECT_KIND + module layout) + _extracted-idioms.md (gold-standard inventory)
  sections: [project_specific_first, state_machine, record_format, legacy_class_names, who_writes, drift_detection]
  mirror_existing: true
  fallback: ai-patterns/align-ledger.md   # source-as-fallback
  cite_evidence: strict

- name: align-guardrails
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (test runner, skip/ignore files, file-size profile) + ai/conventions.md (threshold overrides)
  sections: [project_specific_first, realism_guards, supporting_mechanisms, named_anti_patterns, merge_gates, enforcement]
  mirror_existing: true
  fallback: ai-patterns/align-guardrails.md   # source-as-fallback
  cite_evidence: strict

# AGENTS (.claude/agents/<name>.md)

- name: align-evidence-auditor
  kind: agent
  triggers: { always: true }
  extracts_from: oracle-map.py output (the AL-01 quote check) + _extracted-idioms.md (named inventory) + _extracted-codebase.md § "Tests"
  sections: [persona, contract, six_checks, output]
  mirror_existing: true
  fallback: agents/align-evidence-auditor.md   # source-as-fallback
  cite_evidence: strict

- name: align-idiom-auditor
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-idioms.md (full) + _extracted-codebase.md § "Gold standards"
  sections: [persona, contract, four_checks, where_a_halt_sends_it, output]
  mirror_existing: true
  fallback: agents/align-idiom-auditor.md   # source-as-fallback
  cite_evidence: strict

- name: align-gate-auditor
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Tests" (lint / typecheck / test / coverage commands) + _extracted-idioms.md
  sections: [persona, contract, before_check_1, seventeen_checks, verdict, output]
  mirror_existing: true
  fallback: agents/align-gate-auditor.md   # source-as-fallback
  cite_evidence: strict

- name: align-ledger-auditor
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (PROJECT_KIND) + ai/patterns/align-ledger.md
  sections: [persona, contract, six_reconciliations, output]
  mirror_existing: true
  fallback: agents/align-ledger-auditor.md   # source-as-fallback
  cite_evidence: strict

# RULES (.claude/rules/<name>.md)

- name: align-discipline-references
  kind: reference-pair
  files: [references/align-discipline-catalogue.md]
  triggers: { always: false }   # examples only; phase-4.2-apply.md copies references/ for a detected framework name, and no framework is called this

- name: align-discipline
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Gold standards" + _extracted-idioms.md (full) + _extracted-codebase.md § "Tests"
  sections: [project_specific_first, scope, tier_classification, proof_classes, per_finding_audit, must, must_not, enforcement]
  mirror_existing: true
  fallback: rules/align-discipline.md   # source-as-fallback
  cite_evidence: strict

# COMMANDS (.claude/commands/<name>.md)

- name: align-scan
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md + _extracted-idioms.md (full) + oracle-map.py output
  sections: [read, ask, refute, report]
  mirror_existing: true
  fallback: commands/align-scan.md   # source-as-fallback
  dispatches: [align-evidence-auditor]

- name: align-plan
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (architecture boundaries; domain partitioning)
  sections: [flags, which_rows, in_what_order, write, print]
  mirror_existing: true
  fallback: commands/align-plan.md   # source-as-fallback

- name: align-phase
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-idioms.md + _extracted-codebase.md § "Tests"
  sections: [flags, before_the_first_row, each_row, after_the_last_row, print]
  mirror_existing: true
  fallback: commands/align-phase.md   # source-as-fallback
  dispatches: [align-idiom-auditor]

- name: align-gate
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Tests" + _extracted-idioms.md
  sections: [before, run, verdict, print]
  mirror_existing: true
  fallback: commands/align-gate.md   # source-as-fallback
  dispatches: [align-gate-auditor, align-idiom-auditor]

- name: align-fast
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md + _extracted-idioms.md
  sections: [steps, print]
  mirror_existing: true
  fallback: commands/align-fast.md   # source-as-fallback
  dispatches: [align-idiom-auditor, align-gate-auditor]

- name: align-status
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (PROJECT_KIND for class breakdown)
  sections: [flags, past_its_time, print]
  mirror_existing: true
  fallback: commands/align-status.md   # source-as-fallback
  dispatches: [align-ledger-auditor]

- name: align-final
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md
  sections: [run, verdict, write_and_print]
  mirror_existing: true
  fallback: commands/align-final.md   # source-as-fallback
  dispatches: [align-gate-auditor, align-ledger-auditor]

- name: align-rollback
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (test_runner)
  sections: [flags, steps, print]
  mirror_existing: true
  fallback: commands/align-rollback.md   # source-as-fallback

- name: align-park
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md
  sections: [refuse_and_write_nothing, do]
  mirror_existing: true
  fallback: commands/align-park.md   # source-as-fallback

- name: align-unpark
  kind: command
  triggers: { always: true }
  sections: [halts, writes, print]
  mirror_existing: true
  fallback: commands/align-unpark.md   # source-as-fallback

- name: align-replan
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md
  sections: [flags, steps, print]
  mirror_existing: true
  fallback: commands/align-replan.md   # source-as-fallback
  dispatches: [align-evidence-auditor, align-ledger-auditor]

- name: align-recheck
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (codebase-profile + module names + UI surface inventory) + _extracted-idioms.md
  sections: [flags, find_the_area, scan_it, fix_or_name_the_owner, record_and_print]
  mirror_existing: true
  fallback: commands/align-recheck.md   # source-as-fallback
  dispatches: [align-evidence-auditor, align-idiom-auditor]

- name: align-promote-tier
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (PROJECT_KIND) + _extracted-idioms.md (gate and auth wrappers)
  sections: [refuse, do]
  mirror_existing: true
  fallback: commands/align-promote-tier.md   # source-as-fallback

# SKILLS (.claude/skills/<name>/SKILL.md)

- name: align-detect
  kind: skill
  triggers: { always: true }
  extracts_from: oracle-map.py output + the inventory in fallback order + _extracted-codebase.md (PROJECT_KIND)
  sections: [class_ledger, legacy_class_map, dispatch, missing_things_reduce, output, notes]
  mirror_existing: true
  fallback: skills/align-detect/SKILL.md   # source-as-fallback

- name: find-and-align
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-idioms.md + _extracted-codebase.md § "Tests" + oracle-map.py output + ui-ux token-map.py (when installed)
  sections: [route, detect, decide, fix, verify, record]
  mirror_existing: true
  fallback: skills/find-and-align/SKILL.md   # source-as-fallback
  dispatches: [align-idiom-auditor]

- name: convention-oracle
  kind: skill
  triggers: { always: true }
  extracts_from: the project's lint / stylelint / ls-lint / depcruise / Ruff configs, CI workflows, lockfiles, ai/*.md, ADRs, CONTRIBUTING, ai/glossary.md and the refine-enriched / [CONTESTED: / ## Unsettled conventions markers
  sections: [run_it, tiers, classes, large_results, owners, output, stops]
  mirror_existing: true
  fallback: skills/convention-oracle/SKILL.md   # source-as-fallback

- name: wrapper-adoption-scan
  kind: skill
  triggers: { always: true }
  extracts_from: oracle-map.py output (wrappers.tsv, rules.tsv, exports.tsv, docs.tsv) + _extracted-idioms.md § Wrappers (user-confirmed entries only)
  sections: [run_it, when_it_is_a_finding, classes, owners, output, stops]
  mirror_existing: true
  fallback: skills/wrapper-adoption-scan/SKILL.md   # source-as-fallback

- name: naming-layout-scan
  kind: skill
  triggers: { always: true }
  extracts_from: oracle-map.py output (rules.tsv, docs.tsv, gates.tsv) + .ls-lint.yml + ai/glossary.md + ai/modules.md
  sections: [run_it, when_it_is_a_finding, classes, owners, output, stops]
  mirror_existing: true
  fallback: skills/naming-layout-scan/SKILL.md   # source-as-fallback

- name: convention-ratchet-scan
  kind: skill
  triggers: { always: true }
  extracts_from: oracle-map.py output (exceptions.tsv, rules.tsv, gates.tsv, docs.tsv, ages.tsv) + baseline files + git history to the merge-base
  sections: [run_it, when_it_is_a_finding, classes, owners, output, stops]
  mirror_existing: true
  fallback: skills/convention-ratchet-scan/SKILL.md   # source-as-fallback
```

Every topic is `always: true`: a sweep on any stack passes through the rule, the four auditors and every command, and a class with nothing declared prints `N/A`. An `[EXTRACTION-WEAK]` flag from Phase 2 means: have a person read `_extracted-idioms.md` before the first scan. After the install, Phase 7 suggests `/align-scan` once.
