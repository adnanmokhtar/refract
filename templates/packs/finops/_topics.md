# FinOps pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

Every `fallback:` is the source file itself, copied whole when the repo gives no signal. The six detectors need `unit-cost-probe` beside them: it holds the shared script `cost-lib.sh` and the bill reader `bill-lane.py`.

```yaml
- name: cost-architect
  kind: agent
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md § Infrastructure (provider, managed services, regions/zones) + § Modules (component topology)
  sections: [persona, contract, how_to_work, not_done_when, never, output]
  mirror_existing: true
  fallback: agents/cost-architect.md
  cite_evidence: strict

- name: cost-reviewer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Infrastructure + § Modules (hot paths) + § Cross-cutting concerns (logging, retention, retries)
  sections: [persona, contract, how_to_work, questions, blocker, never, output]
  mirror_existing: true
  fallback: agents/cost-reviewer.md
  cite_evidence: strict

- name: finops-analyst
  kind: agent
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md § Infrastructure (account/project structure, tagging) + ai/finops/unit-economics.md if present
  sections: [persona, contract, how_to_work, blocker, never, output]
  mirror_existing: true
  fallback: agents/finops-analyst.md

- name: unit-economics
  kind: pattern
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Infrastructure (billed components) + ai/business-domain.md (the business unit)
  sections: [hard_rule, settle_first, the_tree, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/unit-economics.md
  cite_evidence: strict

- name: spend-allocation
  kind: pattern
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md § Infrastructure (tagging/labelling in the IaC modules, account structure)
  sections: [hard_rule, settle_first, four_groups, require_at_creation, shared_cost, showback_chargeback, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/spend-allocation.md

- name: commitment-strategy
  kind: pattern
  triggers: { terraform_detected: true }
  extracts_from: _extracted-codebase.md § Infrastructure (long-lived compute/capacity shapes)
  sections: [hard_rule, settle_first, two_numbers, the_amount, the_kind, the_end_date, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/commitment-strategy.md

- name: cost-anomaly-detection
  kind: pattern
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md § Observability (alert routing conventions) + § Infrastructure (groupings with material spend)
  sections: [hard_rule, settle_first, what_to_watch, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/cost-anomaly-detection.md

- name: finops-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Infrastructure + § Anti-patterns + dynamic/feedback-learned.md
  sections: [must, must_not]
  mirror_existing: true
  fallback: rules/finops-principles.md

- name: cost-model
  kind: command
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md § Infrastructure (billed components) + ai/business-domain.md (unit + denominator)
  sections: [settle_first, build, check, output]
  dispatches: finops-analyst
  fallback: commands/cost-model.md

- name: cost-review
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules (hot paths) + § Infrastructure (IaC layout)
  sections: [read_it_all_once, the_questions, what_it_costs, severity, owned_by_other_packs, answer]
  dispatches: cost-reviewer
  fallback: commands/cost-review.md

- name: audit-cost-attribution
  kind: command
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md § Infrastructure (tagging in IaC modules, account structure)
  sections: [settle_first, two_halves, check, output]
  dispatches: finops-analyst
  fallback: commands/audit-cost-attribution.md

- name: cost-guardrails
  kind: command
  triggers: { ci_config_detected: true }
  extracts_from: _extracted-codebase.md § Infrastructure + § Observability (existing alert routing to reuse)
  sections: [what_to_do, stop_and_ask, the_loop, class_and_cure, output]
  fallback: commands/cost-guardrails.md

- name: unit-cost-probe
  kind: skill
  triggers: { always: true }
  fallback: skills/unit-cost-probe/SKILL.md

- name: commitment-coverage
  kind: skill
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }   # commitments are bought in a billing console, not in Terraform (D-18); the skill reads the export
  fallback: skills/commitment-coverage/SKILL.md

- name: egress-trace
  kind: skill
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "\\b(GetObjectCommand|getSignedUrl|generate_presigned_url|StreamableFile)\\b|digitaloceanspaces\\.com|amazonaws\\.com|storage\\.googleapis\\.com|\\b\\w*(PUBLIC|CDN|ASSET)_(BASE_)?URL\\b"   # the static lane needs only object storage or a public URL builder
  fallback: skills/egress-trace/SKILL.md

- name: guardrail-scan
  kind: skill
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "\\b(doctl|gcloud|az|hcloud)\\s+\\S+(\\s+\\S+)?\\s+create\\b|AWSTemplateFormatVersion|Pulumi\\.yaml"   # a billing scope exists: IaC, a runbook-created account, CFN or Pulumi
  fallback: skills/guardrail-scan/SKILL.md

- name: allocation-scan
  kind: skill
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "\\b(doctl|gcloud|az|hcloud)\\s+\\S+(\\s+\\S+)?\\s+create\\b|^\\s*default_tags\\s*\\{"   # resources are created somewhere the policy can tag
  fallback: skills/allocation-scan/SKILL.md

- name: spend-path-scan
  kind: skill
  triggers:
    paid_api_detected: true   # a per-call SDK, LLM usage, a provider host or a billed-category base URL (detect-signals.sh, finops IR-7)
    OR_grep_evidence: "\\b[A-Z][A-Z0-9]*(_[A-Z0-9]+)*_(BASE_URL|API_URL|GATEWAY_URL|API_BASE)\\b"   # a paid API reached by a neutrally named URL has no SDK, host or category word (real-repo lesson); § 0 drops the app's own URLs on read
  fallback: skills/spend-path-scan/SKILL.md

- name: storage-growth-scan
  kind: skill
  triggers:
    orm_detected: true
    OR_grep_evidence: "\\b(PutObjectCommand|put_object|upload_file|putObject|fPutObject|uploadData)\\b|\\bnew\\s+Upload\\s*\\(|emptyDir:"   # tables that grow, or objects the app writes
  fallback: skills/storage-growth-scan/SKILL.md

- name: candidate-pricing
  kind: skill
  triggers:
    always: true   # every cost row any installed pack emits is priced or left `unpriced` here; PX-1 reads any repo's docs
  fallback: skills/candidate-pricing/SKILL.md

- name: spend-anomaly-triage
  kind: skill
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  fallback: skills/spend-anomaly-triage/SKILL.md
```
