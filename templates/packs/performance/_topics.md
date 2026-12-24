# Performance pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`. Every `fallback:` is the source file itself: this pack ships no `_examples/` copies.

```yaml
- name: performance-optimizer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Performance (harness, budgets, APM) + § Tests (perf tests if any) + _extracted-idioms.md (the project's concurrency, cache and pool primitives)
  sections: [contract, what_you_were_given, as_a_build_command_s_lens_the, rank, design_the_fix, stop_when, output_per_finding]
  fallback: agents/performance-optimizer.md
  cite_evidence: strict

- name: performance-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" (cache layer) + § "Data model"
  sections: [must, must_not]
  mirror_existing: true
  fallback: rules/performance-principles.md

- name: perf-audit
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (full)
  sections: [scope, questions, refute, report]
  fallback: commands/perf-audit.md

- name: perf-fix
  kind: command
  triggers: { always: true }
  fallback: commands/perf-fix.md

# n-plus-one-scan is the database pack's: templates/packs/database/_topics.md

- name: request-path-scan
  kind: skill
  triggers: { api_surface_detected: true }   # its scale and queue classes also read deploy manifests; a repo with no server reports each class N/A
  fallback: skills/request-path-scan/SKILL.md

- name: memory-growth-scan
  kind: skill
  triggers: { api_surface_detected: true }   # its limit class also reads deploy manifests; a repo with no long-running server reports each class N/A
  fallback: skills/memory-growth-scan/SKILL.md

- name: caching-scan
  kind: skill
  triggers: { api_surface_detected: true }   # a repo with no cache library or HTTP cache headers reports each class N/A
  fallback: skills/caching-scan/SKILL.md

- name: profile-endpoint
  kind: skill
  triggers: { api_surface_detected: true }
  fallback: skills/profile-endpoint/SKILL.md

- name: memory-leak-hunt
  kind: skill
  triggers: { api_surface_detected: true }
  fallback: skills/memory-leak-hunt/SKILL.md

- name: load-test
  kind: skill
  triggers: { api_surface_detected: true }
  sections: [pick_the_campaign, run_it, output, do_not]
  mirror_existing: true
  fallback: skills/load-test/SKILL.md

- name: web-vitals-field
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  fallback: skills/web-vitals-field/SKILL.md

- name: caching-architect
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" (cache layer + key convention) + § "Data model" (read/write frequency per entity)
  sections: [contract, first_is_a_cache_the_answer, design, stop_when, output]
  fallback: agents/caching-architect.md

- name: lazy-loading
  kind: pattern
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md § Modules (route map) + _extracted-idioms.md (router + image primitive)
  sections: [what_to_defer, what_not_to_defer, islands, detectors, proof]
  mirror_existing: true
  fallback: ai-patterns/lazy-loading.md

- name: inp-responsiveness
  kind: pattern
  triggers: { primary_frontend_framework_detected: true }
  fallback: ai-patterns/inp-responsiveness.md

- name: bundle-perf
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md § Frontend (build tool, route map, bundle budget) + _extracted-idioms.md (image + font primitives)
  sections: [scope, the_questions, refute, measure, report]
  fallback: commands/bundle-perf.md

- name: profile-perf
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Performance (profiler, slow-query log, APM) + § Modules
  sections: [know_the_target, profile, the_cause_and_its_siblings, fix_only_when_asked, report]
  fallback: commands/profile-perf.md
```
