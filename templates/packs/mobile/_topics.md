# Mobile pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`. Every `fallback:` is the source file itself. Store dates and platform limits keep the page that publishes them when a project's copy is written.

```yaml
- name: mobile-architect
  kind: agent
  triggers: { mobile_framework_detected: true }
  extracts_from: _extracted-codebase.md § Stack (mobile framework) + § Modules
  sections: [persona, contract, design, output]
  fallback: agents/mobile-architect.md
  cite_evidence: strict

- name: mobile-principles
  kind: rule
  triggers: { mobile_framework_detected: true }
  extracts_from: _extracted-codebase.md § Conventions
  sections: [project_specific_first, must]
  mirror_existing: true
  fallback: rules/mobile-principles.md

- name: render-discipline
  kind: rule
  triggers: { mobile_framework_detected: true }
  extracts_from: _extracted-codebase.md § Stack (mobile framework) + _extracted-idioms.md § State management
  sections: [project_specific_first, the_8_detectors, must_not]
  mirror_existing: true
  fallback: rules/render-discipline.md
  cite_evidence: strict

- name: app-store-reviewer
  kind: agent
  triggers: { mobile_framework_detected: true }
  sections: [persona, contract, what_gets_missed, output_format]
  fallback: agents/app-store-reviewer.md

- name: offline-sync-auditor
  kind: agent
  triggers: { mobile_framework_detected: true }
  extracts_from: _extracted-idioms.md § State management + § Storage + _extracted-codebase.md § Modules
  sections: [persona, contract, trace_each_entity_in_turn, labels, stop, output]
  fallback: agents/offline-sync-auditor.md
  cite_evidence: strict

- name: device-performance-auditor
  kind: agent
  triggers: { mobile_framework_detected: true }
  extracts_from: _extracted-codebase.md § Stack (mobile framework) + ai/runtime/perf-budgets.md (or the project's sibling)
  sections: [persona, contract, measure, output]
  fallback: agents/device-performance-auditor.md
  cite_evidence: strict

- name: add-screen
  kind: command
  triggers: { mobile_framework_detected: true }
  sections: [pack_overlay_one_screen]
  fallback: commands/add-screen.md

- name: add-feature
  kind: command
  triggers: { mobile_framework_detected: true }
  sections: [where_the_procedure_that_lived_here_went, when_it_is_missing]
  fallback: commands/add-feature.md

- name: optimize-bundle
  kind: command
  triggers: { mobile_framework_detected: true }
  sections: [published_limits, work, when_the_user_picks_some]
  fallback: commands/optimize-bundle.md

- name: refactor
  kind: command
  triggers: { mobile_framework_detected: true }
  sections: [pack_overlay_mobile]
  fallback: commands/refactor.md

- name: mobile-audit
  kind: command
  triggers: { mobile_framework_detected: true }
  extracts_from: _extracted-codebase.md § Stack (RN / Expo / Flutter / native AND the resolved versions from the lockfile and build files — targetSdk, deployment target, compiler modes gate the rules) + the entry points (navigators, link filters, push handlers, jobs) + CNG + the release artifact + the device harness
  sections: [scope, questions, refute, report]
  fallback: commands/mobile-audit.md

- name: mobile-fix
  kind: command
  triggers: { mobile_framework_detected: true }
  fallback: commands/mobile-fix.md

- name: app-size-scan
  kind: skill
  triggers: { mobile_framework_detected: true }
  sections: [classes, measure, output]
  fallback: skills/app-size-scan/SKILL.md
  cite_evidence: strict

- name: native-bridge-audit
  kind: skill
  triggers: { mobile_framework_detected: true, native_bridge_present: true }
  sections: [classes, prove_it, output]
  fallback: skills/native-bridge-audit/SKILL.md
  cite_evidence: strict

- name: platform-conventions-audit
  kind: skill
  triggers: { mobile_framework_detected: true }
  extracts_from: per-platform build configs (Gradle targetSdk, AndroidManifest.xml, res/values themes, Info.plist, app.json) — no _extracted-* section is required; the conventions are inferred from the code
  sections: [classes, verbs_and_polish, prove_it, output]
  fallback: skills/platform-conventions-audit/SKILL.md
  cite_evidence: strict

- name: device-harness
  kind: skill
  triggers: { mobile_framework_detected: true }
  sections: [rules, steps, lifecycle_checks, output]
  fallback: skills/device-harness/SKILL.md

- name: mobile-lifecycle-scan
  kind: skill
  triggers: { mobile_framework_detected: true }
  sections: [classes, prove_it, output]
  fallback: skills/mobile-lifecycle-scan/SKILL.md
  cite_evidence: strict

- name: mobile-a11y-scan
  kind: skill
  triggers: { mobile_framework_detected: true }
  sections: [classes, prove_it, output]
  fallback: skills/mobile-a11y-scan/SKILL.md
  cite_evidence: strict

- name: mobile-perf-scan
  kind: skill
  triggers: { mobile_framework_detected: true }
  sections: [classes, prove_it, output]
  fallback: skills/mobile-perf-scan/SKILL.md
  cite_evidence: strict

- name: offline-sync-scan
  kind: skill
  triggers: { mobile_framework_detected: true }
  sections: [classes, prove_it, output]
  fallback: skills/offline-sync-scan/SKILL.md
  cite_evidence: strict

- name: store-compliance-scan
  kind: skill
  triggers: { mobile_framework_detected: true }
  sections: [the_dated_store_gates, classes, prove_it, output]
  fallback: skills/store-compliance-scan/SKILL.md
  cite_evidence: strict

- name: app-lifecycle
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, what_dies, how_long_may_it_run, which_mechanism, bringing_the_user_back, test]
  fallback: ai-patterns/app-lifecycle.md

- name: offline-sync
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, choose, the_write, conflicts, online, test]
  fallback: ai-patterns/offline-sync.md

- name: native-storage
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, choose, secrets, biometric_gated_secrets, the_rest]
  fallback: ai-patterns/native-storage.md

- name: deep-linking
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, three_ways_in, one_path, defensive_patterns, test]
  fallback: ai-patterns/deep-linking.md

- name: permissions
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, four_states, works_without_it, declarations]
  fallback: ai-patterns/permissions.md

- name: push-notifications
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, asking, the_token, showing, a_tap_arrives_three_ways, test]
  fallback: ai-patterns/push-notifications.md

- name: ota-updates
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, what_may_go, tie_it_to_the_build, send_it, when_the_user_must_update, providers]
  fallback: ai-patterns/ota-updates.md

- name: mobile-api-contract
  kind: ai-pattern
  triggers: { mobile_framework_detected: true, api_client_present: true }
  sections: [hard_rule, project_specific_block, what_breaks_an_old_app, the_app_reads_tolerantly, the_lowest_supported_version, switches_on_the_server, removing_something]
  fallback: ai-patterns/mobile-api-contract.md

- name: release-pipeline
  kind: ai-pattern
  triggers: { mobile_framework_detected: true }
  sections: [hard_rule, project_specific_block, three_apps, keys, the_job, store_dates, testers_first]
  fallback: ai-patterns/release-pipeline.md
```
