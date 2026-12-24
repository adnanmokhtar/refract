# Learning pack: topic specs

This pack is the machinery the other packs are built with, so almost every topic is always on. Schema: `~/.claude/templates/packs/backend/_topics.md`.

**`fallback:` names the source file itself.** These files ship the same to every project; there is nothing to author, so there is no `_examples/` folder. A new topic here does the same. `extract-base-class-idiom` covers all five unit kinds through its `unit_kind` input; there is no separate composable, wrapper or service extractor. `knowledge-ref-scan/scripts/kn_common.py` is the reader the other four detectors import, so ship them together.

```yaml
- name: knowledge-curator
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (full) — to know which patterns/decisions exist + dynamic/ files
  sections: [persona, methodology, promotion_rules, project_specific_dynamic_files, output_format]
  fallback: agents/knowledge-curator.md
  cite_evidence: lenient

- name: convention-drift-detector
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Conventions + § "Anti-patterns" + ai/conventions.md if exists
  sections: [persona, drift_detection_methodology, project_conventions_to_watch, output_format]
  fallback: agents/convention-drift-detector.md

- name: pattern-emergence-watcher
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Recent activity" + § Modules + dynamic/learned-patterns.md if exists
  sections: [persona, recurrence_threshold, project_pattern_promotion_signals, output_format]
  fallback: agents/pattern-emergence-watcher.md

- name: extract-project-context
  kind: skill
  triggers: { always: true }
  fallback: skills/extract-project-context/SKILL.md

- name: extract-codebase-overview
  kind: skill
  triggers: { always: true }
  fallback: skills/extract-codebase-overview/SKILL.md

- name: extract-business-context
  kind: skill
  triggers: { always: true }
  fallback: skills/extract-business-context/SKILL.md

- name: extract-base-class-idiom
  kind: skill
  triggers: { codebase_has_load_bearing_units: true }
  fallback: skills/extract-base-class-idiom/SKILL.md


- name: extract-domain-entities-deeply
  kind: skill
  triggers: { refine_mode: true, business_domain_detected: true }
  extracts_from: _extracted-codebase.md § Data model / § Modules + ORM model files + migrations
  fallback: skills/extract-domain-entities-deeply/SKILL.md

- name: extract-architecture-deeply
  kind: skill
  triggers: { refine_mode: true }
  extracts_from: _extracted-codebase.md § Modules / § Architecture + import graph
  fallback: skills/extract-architecture-deeply/SKILL.md

- name: extract-flows-deeply
  kind: skill
  triggers: { refine_mode: true }
  extracts_from: _extracted-codebase.md § API surface + lifecycle events from extract-domain-entities-deeply
  fallback: skills/extract-flows-deeply/SKILL.md

- name: extract-conventions-emerging
  kind: skill
  triggers: { refine_mode: true }
  extracts_from: _extracted-codebase.md (full) — sweep for recurring patterns
  fallback: skills/extract-conventions-emerging/SKILL.md

- name: extract-hotpaths
  kind: skill
  triggers: { refine_mode: true, backend_track: true }
  extracts_from: _extracted-codebase.md § API surface / § Data model + monitoring config if accessible
  fallback: skills/extract-hotpaths/SKILL.md

- name: extract-failures-from-history
  kind: skill
  triggers: { refine_mode: true, git_log_accessible: true, min_commits: 30 }
  extracts_from: git log + (opt-in) docs/postmortems/ if --include-incidents=<path>
  fallback: skills/extract-failures-from-history/SKILL.md

- name: compute-anchor-density
  kind: skill
  triggers: { refine_mode: true }
  extracts_from: every Phase-4-generated artifact + _extracted-codebase.md + _refine-extract.md
  fallback: skills/compute-anchor-density/SKILL.md

- name: setup-quality-scoring
  kind: ai-pattern
  triggers: { refine_mode: true }
  fallback: ai-patterns/setup-quality-scoring.md

- name: apply-pack-adaptation
  kind: skill
  triggers: { always: true }
  fallback: skills/apply-pack-adaptation/SKILL.md

- name: refresh-knowledge
  kind: command
  triggers: { always: true }
  fallback: commands/refresh-knowledge.md

- name: detect-drift
  kind: command
  triggers: { always: true }
  fallback: commands/detect-drift.md

- name: promote-pattern
  kind: command
  triggers: { always: true }
  fallback: commands/promote-pattern.md

- name: promote-decision
  kind: command
  triggers: { always: true }
  mirror_existing: true
  fallback: commands/promote-decision.md

- name: audit-knowledge
  kind: command
  triggers: { always: true }
  mirror_existing: true
  fallback: commands/audit-knowledge.md

- name: learn-from-task
  kind: command
  triggers: { always: true }
  fallback: commands/learn-from-task.md

- name: recall
  kind: command
  triggers: { always: true }
  fallback: commands/recall.md

- name: eval
  kind: command
  triggers: { always: true }
  fallback: commands/eval.md

- name: knowledge-ref-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/knowledge-ref-scan/SKILL.md

- name: knowledge-fact-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/knowledge-fact-scan/SKILL.md

- name: memory-hygiene-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/memory-hygiene-scan/SKILL.md

- name: decision-record-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/decision-record-scan/SKILL.md

- name: context-load-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/context-load-scan/SKILL.md
```
