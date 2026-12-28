# DevOps pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`. Every `fallback:` is the source file itself.

```yaml
- name: devops-architect
  kind: agent
  triggers: { ci_or_dockerfile_detected: true }
  extracts_from: _extracted-codebase.md § Stack (build tools) + .github/workflows scan + Dockerfile if any
  sections: [contract, choose_the_target, what_the_design_must_hold, stop, output]
  fallback: agents/devops-architect.md
  cite_evidence: strict

- name: ci-reviewer
  kind: agent
  triggers: { ci_config_detected: true }
  extracts_from: _extracted-codebase.md (CI config files)
  sections: [contract, read, judge, the_three_checks_that_are_yours, not_graded_here, output]
  fallback: agents/ci-reviewer.md

- name: deployment-engineer
  kind: agent
  triggers: { dockerfile_or_k8s_detected: true }
  extracts_from: _extracted-codebase.md (deploy artifacts)
  sections: [contract, read, judge_the_rows, decide_s1_to_s5, advice_you_may_give, not_graded_here, output]
  fallback: agents/deployment-engineer.md

- name: cicd-pipeline
  kind: pattern
  triggers: { ci_config_detected: true }
  extracts_from: _extracted-codebase.md (CI config files + scripts)
  sections: [versions_are_looked_up_never_copied, example, principles, enforcement, forbidden]
  mirror_existing: true
  fallback: ai-patterns/cicd-pipeline.md

- name: deployment
  kind: pattern
  triggers: { dockerfile_or_k8s_detected: true }
  extracts_from: _extracted-codebase.md (deploy artifacts)
  sections: [the_path, migrations_and_code, promote_the_same_digest, rollback, health, review_checklist, forbidden]
  mirror_existing: true
  fallback: ai-patterns/deployment.md

- name: devops-principles
  kind: rule
  triggers: { ci_or_dockerfile_detected: true }
  extracts_from: _extracted-codebase.md (CI config + secrets handling)
  sections: [must, must_not, should]
  mirror_existing: true
  fallback: rules/devops-principles.md

- name: dockerize
  kind: command
  triggers: { container_target_likely: true }
  fallback: commands/dockerize.md

- name: add-ci
  kind: command
  triggers: { vcs_detected: true }
  fallback: commands/add-ci.md

- name: deploy-stage
  kind: command
  triggers: { deploy_target_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (deploy mechanism + target env) + CI config (green-gate)
  sections: [flags, phase_1_before, phase_2_deploy_and_watch, phase_3_is_it_safe_or_only, phase_4_record, output]
  fallback: commands/deploy-stage.md

- name: rollback-deploy
  kind: command
  triggers: { deploy_target_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (deploy mechanism + revision-history source + the deploy ledger that records which revisions were healthy)
  sections: [steps, output]
  fallback: commands/rollback-deploy.md

- name: release
  kind: command
  triggers: { deploy_target_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (production deploy mechanism, progressive-delivery objects — Argo Rollouts, Flagger, mesh weights, cloud traffic splits — flag provider) + the deploy ledger + ai/runs/<run>/verdict.json
  sections: [the_premise, phase_1_the_gate, phase_2_the_plan, phase_3_execute, phase_4_record, result]
  fallback: commands/release.md

- name: devops-audit
  kind: command
  triggers: { ci_or_dockerfile_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (CI files, deploy units, images, compose sets, render roots, release tooling)
  sections: [scope, the_questions, refute_every_candidate, report]
  fallback: commands/devops-audit.md

- name: devops-fix
  kind: command
  triggers: { ci_or_dockerfile_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (CI files, deploy units, images, compose sets)
  sections: [what_to_fix, ask_before_these, each_finding_one_at_a_time, after_the_last_finding, output]
  fallback: commands/devops-fix.md

- name: container-build-scan
  kind: skill
  triggers: { dockerfile_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (Dockerfiles, build invocations and targets, base images, stack lanes)
  fallback: skills/container-build-scan/SKILL.md

- name: release-security
  kind: skill
  triggers: { dockerfile_detected: true }
  fallback: skills/release-security/SKILL.md

- name: monitor-deploy
  kind: skill
  triggers: { deploy_target_detected: true }
  fallback: skills/monitor-deploy/SKILL.md

- name: progressive-delivery
  kind: skill
  triggers: { deploy_target_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (rollout objects, flag registries and SDKs, metrics backends)
  fallback: skills/progressive-delivery/SKILL.md

- name: gitops-audit
  kind: skill
  triggers: { k8s_or_gitops_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (CD targets, the namespaces they own, imperative deploy scripts)
  fallback: skills/gitops-audit/SKILL.md

- name: pipeline-integrity-scan
  kind: skill
  triggers: { ci_config_detected: true }
  extracts_from: _extracted-codebase.md (CI config files)
  fallback: skills/pipeline-integrity-scan/SKILL.md

- name: deploy-safety-scan
  kind: skill
  triggers: { deploy_target_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (deploy units, manifests, migration runner, service roots)
  fallback: skills/deploy-safety-scan/SKILL.md

- name: release-integrity-scan
  kind: skill
  triggers: { ci_config_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (release units, registries, release tooling, version sources)
  fallback: skills/release-integrity-scan/SKILL.md

- name: pipeline-cache-scan
  kind: skill
  triggers: { ci_config_detected: true }
  extracts_from: _extracted-codebase.md (CI config files)
  fallback: skills/pipeline-cache-scan/SKILL.md

- name: compose-scan
  kind: skill
  triggers: { container_target_likely: true }
  extracts_from: _extracted-codebase.md § Deploy (compose files, the invocations that load them, profiles, host env)
  fallback: skills/compose-scan/SKILL.md

- name: platform-engineer
  kind: agent
  triggers: { ci_config_detected: true }
  extracts_from: _extracted-codebase.md § Deploy (CI files, images, IaC roots) + ai/runtime/
  sections: [contract, output, boundary]
  fallback: agents/platform-engineer.md
```
