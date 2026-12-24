# Migration pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`. The V1 and V2 facts come from `.claude/_extracted-codebase.md § Migration`. Without that section each topic is copied from the file its `fallback:` names.

```yaml
# PATTERNS (ai/patterns/<name>.md)

- name: feature-port
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Migration (V1 root + V2 root + feature inventory) + _extracted-idioms.md (V1 service / repo / controller idioms: useful for "what shape does V1 use" anchor)
  sections: [project_specific_first, before_writing, axis_lookup, fix_rules, rows_that_move_stores, traffic]
  mirror_existing: true
  fallback: ai-patterns/feature-port.md   # source-as-fallback
  cite_evidence: strict

- name: parity-testing
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Tests (test framework + colocation + factories) + _extracted-codebase.md § "Migration"
  sections: [project_specific_first, tolerance, which_recipe, what_to_compare, how_a_parity_suite_lies]
  mirror_existing: true
  fallback: ai-patterns/parity-testing.md   # source-as-fallback
  cite_evidence: strict

- name: migration-ledger
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Migration (existing ledger if any, OR the feature inventory derived from V1 module list)
  sections: [project_specific_first, the_file, statuses, other_fields, who_writes, when_the_ledger_and_the_repo_disagree]
  mirror_existing: true
  fallback: ai-patterns/migration-ledger.md   # source-as-fallback
  cite_evidence: strict

- name: migration-guardrails
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Migration (V1/V2 roots, cutover mechanism) + ai/migration/_v2-anchors.md (v1_status, parity-test root) + _extracted-idioms.md (error handler, shared wrappers the anti-patterns name)
  sections: [project_specific_first, v1s_status, tiers, required_artifacts_per_feature, the_thirteen_halts, closure_verbs, stage_gates, who_approves_a_heavy_row, when_v2s_conventions_move, what_every_run_ends_with, named_mistakes]
  mirror_existing: true
  fallback: ai-patterns/migration-guardrails.md   # source-as-fallback
  cite_evidence: strict

# AGENTS (.claude/agents/<name>.md)

- name: migration-architect
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (full) + _extracted-idioms.md (full) + _extracted-business.md (constraints + maturity stage)
  sections: [persona, contract, refuse_to_plan_when, decide, output]
  mirror_existing: true
  fallback: agents/migration-architect.md   # source-as-fallback

- name: parity-auditor
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "API surface" + § Tests + § "Migration"
  sections: [persona, contract, finding_and_judging, stage_gates, the_audit_document, output]
  mirror_existing: true
  fallback: agents/parity-auditor.md   # source-as-fallback

# RULES (.claude/rules/<name>.md)

- name: migration-discipline
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Migration" + _extracted-idioms.md § Concurrency (so the rule cites the project's actual primitives) + ai/decisions/ (any prior migration ADRs)
  sections: [hard_rule, must, must_not, where_the_rest_is]
  mirror_existing: true
  fallback: rules/migration-discipline.md   # source-as-fallback
  cite_evidence: strict

- name: migration-discipline-references
  kind: reference-pair
  files: [references/migration-discipline-catalogue.md]
  triggers: { always: false }   # not installed: Phase 4.2 copies a reference only for a detected framework

# SKILLS (.claude/skills/<name>/SKILL.md)

- name: extract-v1-contract
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules (V1 module shape) + § "API surface" (V1 endpoints if any)
  fallback: skills/extract-v1-contract/SKILL.md   # source-as-fallback

- name: parity-test-generate
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Tests + § "API surface"
  fallback: skills/parity-test-generate/SKILL.md   # source-as-fallback

- name: perf-uplift-survey
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Performance hot paths" + _extracted-idioms.md § Concurrency + § "Data access" + DB pool config
  fallback: skills/perf-uplift-survey/SKILL.md   # source-as-fallback

- name: paired-inventory
  kind: skill
  triggers: { always: true }
  fallback: skills/paired-inventory/SKILL.md   # source-as-fallback

- name: surface-parity-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/surface-parity-scan/SKILL.md   # source-as-fallback

- name: semantics-parity-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/semantics-parity-scan/SKILL.md   # source-as-fallback

- name: side-effect-parity-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/side-effect-parity-scan/SKILL.md   # source-as-fallback

- name: data-cutover-orchestrate
  kind: skill
  triggers: { always: true }
  fallback: skills/data-cutover-orchestrate/SKILL.md   # source-as-fallback

- name: cutover-routing-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/cutover-routing-scan/SKILL.md   # source-as-fallback

- name: parity-proof-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/parity-proof-scan/SKILL.md   # source-as-fallback

# COMMANDS (.claude/commands/<name>.md)

- name: compare-v1
  kind: command
  triggers: { always: true }
  extracts_from: V1 root + V2 root from `.claude/_extracted-codebase.md § Migration` + ai/migration/ledger.md (v1_commit_pinned) + ai/migration/_v2-anchors.md (roots:) + ai/migration/pair-map.tsv + ai/migration/v1-inventory/ (solo mode)
  sections: [read, ask_pair_by_pair, refute_then_keep, report]
  mirror_existing: true
  fallback: commands/compare-v1.md   # source-as-fallback

- name: find-and-fix
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md + _extracted-idioms.md + ai/migration/ledger.md
  mirror_existing: true
  fallback: commands/find-and-fix.md   # source-as-fallback

- name: port-feature
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (full) + _extracted-idioms.md (full) + _extracted-business.md
  mirror_existing: true
  fallback: commands/port-feature.md   # source-as-fallback

- name: migrate
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Migration" (V1 root, V2 root, feature inventory) + V1 codebase scan + V2 codebase scan
  fallback: commands/migrate.md   # source-as-fallback

- name: migration-sync
  kind: command
  triggers: { always: true }
  extracts_from: _v2-anchors.md (v1_root + v1_remote + v1_branch) + V1 git log delta + ai/migration/ledger.md + ai/migration/sync-state.md
  fallback: commands/migration-sync.md   # source-as-fallback

- name: migration-scan
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Migration" (V1 root, V2 root, feature inventory) + V1 codebase scan + V2 codebase scan
  fallback: commands/migration-scan.md   # source-as-fallback

- name: migration-plan
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/scan-report.md + ai/migration/ledger.md + ai/architecture.md + ai/decisions/
  fallback: commands/migration-plan.md   # source-as-fallback

- name: migration-phase
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/plan.md + ai/migration/ledger.md + ai/conventions.md + ai/patterns/
  fallback: commands/migration-phase.md   # source-as-fallback

- name: migration-fast
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/plan.md + ai/migration/ledger.md + ai/conventions.md + ai/patterns/
  fallback: commands/migration-fast.md   # source-as-fallback

- name: migration-gate
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/plan.md + ai/migration/ledger.md + ai/migration/audits/
  fallback: commands/migration-gate.md   # source-as-fallback

- name: migration-final
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/ledger.md + ai/migration/_history.md + ai/migration/audits/ + ADRs
  fallback: commands/migration-final.md   # source-as-fallback

- name: migration-recheck
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (codebase-profile + UI surface inventory + module names) + ai/migration/ledger.md + ai/migration/plan.md (only when --phase=<N> is passed)
  fallback: commands/migration-recheck.md   # source-as-fallback

- name: migration-replan
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/ledger.md + ai/migration/plan.md + ai/migration/_history.md + ai/failures/
  fallback: commands/migration-replan.md   # source-as-fallback

- name: migration-rollback
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/plan.md + ai/migration/_history.md + .claude/backups/migration-phase-<N>-<ts>/
  fallback: commands/migration-rollback.md   # source-as-fallback

- name: migration-park
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/ledger.md
  fallback: commands/migration-park.md   # source-as-fallback

- name: migration-unpark
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/ledger.md + ai/migration/parked/
  fallback: commands/migration-unpark.md   # source-as-fallback

- name: migration-promote-tier
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/ledger.md
  fallback: commands/migration-promote-tier.md   # source-as-fallback

- name: migration-deprecate
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/ledger.md + ai/decisions/
  fallback: commands/migration-deprecate.md   # source-as-fallback

- name: draft-phase-adrs
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/audits/ + ai/migration/audits/phase-<N>.md
  fallback: commands/draft-phase-adrs.md   # source-as-fallback

- name: cross-repo-task
  kind: command
  triggers: { always: true }
  extracts_from: ai/migration/ledger.md + sibling-repo identifiers from _extracted-codebase.md
  fallback: commands/cross-repo-task.md   # source-as-fallback

- name: migration-status
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Migration" (ledger path) + (optionally) git log
  mirror_existing: true
  fallback: commands/migration-status.md   # source-as-fallback
```
