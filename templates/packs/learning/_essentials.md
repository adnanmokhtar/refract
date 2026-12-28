---
track: learning
purpose: Meta-track that keeps Claude's project knowledge fresh, detects convention drift, AND (round-two) deepens the setup against the real codebase. ALWAYS included regardless of --minimal.
essentials:
  agents: [knowledge-curator, convention-drift-detector, pattern-emergence-watcher]
  commands: [audit-knowledge, refresh-knowledge, detect-drift, learn-from-task, eval, recall]
  skills: [extract-field-facts, extract-project-context, knowledge-ref-scan, knowledge-fact-scan, memory-hygiene-scan, decision-record-scan, context-load-scan]
  rules: []
  ai-patterns: []
refine_mode_skills:
  - extract-domain-entities-deeply
  - extract-architecture-deeply
  - extract-flows-deeply
  - extract-conventions-emerging
  - extract-hotpaths
  - extract-failures-from-history
  - compute-anchor-density
refine_mode_patterns:
  - setup-quality-scoring
---

# Learning: essentials

Always included, even with `--minimal`, which leaves out only `promote-pattern` and `promote-decision`. All skills are copied to every project; the lists only decide what minimal names.

- **Which class each of the five detectors owns:** `templates/snippets/precedents/learning.md`. Where entries go and when they are promoted: `templates/snippets/learning-sink.md`. What only this project knows about a field: `.claude/skills/<field>-facts/SKILL.md`, written by `extract-field-facts`.
- **`refine_mode_skills`** run only with `/setup-project --refine` (Phases 2.7 to 2.12 and 5.5).
- **`rules: []` on purpose:** the pack is in every project, so a rule here would cost every session.
