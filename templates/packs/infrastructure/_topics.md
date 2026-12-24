# Infrastructure pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`. Every `fallback:` is the source file itself.

```yaml
- name: infra-architect
  kind: agent
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md § Stack (infra files) + deployment artifacts
  sections: [persona, contract, read_first, compute_platform_decision, decide_each_layer, stop, output]
  fallback: agents/infra-architect.md
  cite_evidence: strict

- name: kubernetes-architect
  kind: agent
  triggers: { k8s_detected: true }
  extracts_from: _extracted-codebase.md (k8s manifests + cluster version + ingressclass/gateway CRDs)
  sections: [persona, contract, read_first, is_it_worth_a_cluster, how_many_clusters, how_are_tenants_kept_apart, ingress_or_gateway_api, when_is_it_upgraded, is_a_mesh_earned, stop, output]
  fallback: agents/kubernetes-architect.md

- name: k8s-reviewer
  kind: agent
  triggers: { k8s_detected: true }
  extracts_from: _extracted-codebase.md § Infra (Kustomize roots, charts and values files, CD targets, runbook install lines, target minor, Helm major) + the sibling manifest per kind
  sections: [persona, contract, read_first, judge_each_row, only_you_check, production_grade_verdict, not_graded_here, stop, output]
  fallback: agents/k8s-reviewer.md

- name: infra-reviewer
  kind: agent
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "^\\s*(proxy_pass|reverse_proxy)\\b|AWSTemplateFormatVersion|aws-cdk-lib|@pulumi/|\\b(pg_dump|mysqldump|velero)\\b|\\b(doctl|gcloud|az|hcloud)\\s+\\S+(\\s+\\S+)?\\s+create\\b"
  extracts_from: _extracted-codebase.md § Infra (IaC roots and the env each deploys, CI apply jobs and runbook deploy lines, stateful stores, functions and queues, proxy/LB/CDN configs, DNS and certificates) + the sibling module per resource kind
  sections: [persona, contract, read_first, judge_each_row, only_you_check, not_graded_here, stop, output]
  fallback: agents/infra-reviewer.md

- name: zero-downtime-deploys
  kind: pattern
  triggers: { dockerfile_or_k8s_detected: true }
  extracts_from: _extracted-codebase.md (deploy artifacts) + _extracted-codebase.md § "Data model" (migrations may need pre-deploy)
  sections: [hard_rule, project_specific_block, pick_the_rollout, migrations, graceful_shutdown, see_it, forbidden]
  mirror_existing: true
  fallback: ai-patterns/zero-downtime-deploys.md

- name: infra-principles
  kind: rule
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  extracts_from: _extracted-codebase.md (infra files)
  sections: [project_specific_first, hard_rule, must, must_not]
  mirror_existing: true
  fallback: rules/infra-principles.md

- name: k8s-generate
  kind: command
  triggers: { container_target_likely: true }
  fallback: commands/k8s-generate.md

- name: infra-audit
  kind: command
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "helm\\s+(upgrade|install)\\b|^\\s*(proxy_pass|reverse_proxy)\\b|AWSTemplateFormatVersion|aws-cdk-lib|@pulumi/|\\b(pg_dump|mysqldump|velero)\\b|\\b(doctl|gcloud|az|hcloud)\\s+\\S+(\\s+\\S+)?\\s+create\\b"
  extracts_from: _extracted-codebase.md § Infra (IaC engines and lock files; render roots and the env -> CD-target map incl. runbook deploy lines; target Kubernetes minor; platform installs and their pins; edge hops; stateful stores and backup paths; queues and functions) + the installed owner packs and judges
  sections: [scope, questions, refute, report]
  fallback: commands/infra-audit.md

- name: infra-fix
  kind: command
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "helm\\s+(upgrade|install)\\b|^\\s*(proxy_pass|reverse_proxy)\\b|AWSTemplateFormatVersion|aws-cdk-lib|@pulumi/|\\b(pg_dump|mysqldump|velero)\\b|\\b(doctl|gcloud|az|hcloud)\\s+\\S+(\\s+\\S+)?\\s+create\\b"
  fallback: commands/infra-fix.md

- name: k8s-render-scan
  kind: skill
  triggers:
    k8s_detected: true
    OR_grep_evidence: "^kind:\\s*Kustomization|^apiVersion:\\s*v2$|helm\\s+(upgrade|install|template)\\b|argoproj\\.io/|fluxcd\\.io/"
  extracts_from: _extracted-codebase.md § Infra (Kustomize roots, charts and values files, CD targets, Helm major and target Kubernetes minor)
  fallback: skills/k8s-render-scan/SKILL.md

- name: k8s-availability-scan
  kind: skill
  triggers:
    k8s_detected: true
    OR_grep_evidence: "^kind:\\s*(Deployment|StatefulSet|DaemonSet|PodDisruptionBudget|HorizontalPodAutoscaler|ScaledObject|Rollout)\\b|helm\\s+(upgrade|install)\\b"
  extracts_from: _extracted-codebase.md § Infra (k8s-render-scan § 0 render per env, the platform inventory, target minor, node pools, the app's drain constant)
  fallback: skills/k8s-availability-scan/SKILL.md

- name: k8s-wiring-scan
  kind: skill
  triggers:
    k8s_detected: true
    OR_grep_evidence: "^kind:\\s*(Service|Ingress|HTTPRoute|NetworkPolicy|CronJob|Job|RoleBinding|ClusterRoleBinding|ServiceAccount)\\b"
  extracts_from: _extracted-codebase.md § Infra (k8s-render-scan § 0 render per env, CD targets, the platform inventory, CNI, Reloader/ESO presence)
  fallback: skills/k8s-wiring-scan/SKILL.md

- name: k8s-api-version-scan
  kind: skill
  triggers:
    k8s_detected: true
    OR_grep_evidence: "^apiVersion:\\s*\\S+/v\\d+(alpha|beta)\\d+|kind:\\s*(CustomResourceDefinition|ClusterPolicy|ValidatingAdmissionPolicy)\\b|pod-security\\.kubernetes\\.io/enforce|kubernetes\\s+cluster\\s+create"
  extracts_from: _extracted-codebase.md § Infra (k8s-render-scan § 0 render, the target minor(s) from runbooks/IaC/CI, policy engines, the platform inventory)
  fallback: skills/k8s-api-version-scan/SKILL.md

- name: edge-reliability-scan
  kind: skill
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "^\\s*(proxy_pass|reverse_proxy|upstream)\\b|^(FROM|\\s*image:)\\s*\\S*(nginx|caddy|traefik|haproxy|envoy)|nginx\\.ingress\\.kubernetes\\.io/|\\b(origin_read_timeout|idle_timeout|keepAliveTimeout)\\b"
  extracts_from: _extracted-codebase.md § Infra (proxy configs incl. k8s-render-scan § 0 embedded/, proxy image tags, LB/CDN IaC, app-server timeout settings, the route classes that stream, upload or run long)
  fallback: skills/edge-reliability-scan/SKILL.md

- name: serverless-reliability-scan
  kind: skill
  triggers:
    terraform_detected: true
    OR_grep_evidence: "resource\\s+\"(aws_lambda_function|aws_sqs_queue|aws_lambda_event_source_mapping|google_cloud_run_v2_service|google_cloudfunctions2_function|azurerm_(linux|windows)_function_app)\"|AWS::(Serverless::Function|Lambda::Function|SQS::Queue)|\\[\\[queues\\.consumers\\]\\]|\"functionTimeout\""
  extracts_from: _extracted-codebase.md § Infra (functions and their triggers per engine, queues and redrive, API Gateway integrations, Cloud Run / Azure / Cloudflare consumer settings, the downstream each function calls)
  fallback: skills/serverless-reliability-scan/SKILL.md

- name: iac-cost-scan
  kind: skill
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "resource\\s+\"(aws_nat_gateway|aws_ebs_volume|aws_eip|aws_cloudwatch_log_group|aws_autoscaling_group|aws_dynamodb_table|google_cloud_run_v2_service)\"|^\\s*(maxReplicas|maxReplicaCount):|\\b(doctl|gcloud|az|hcloud)\\s+\\S+(\\s+\\S+)?\\s+create\\b"
  extracts_from: _extracted-codebase.md § Infra (IaC roots and their environments, runbook create lines with size slugs and node counts, autoscaler ceilings from k8s-render-scan § 0, installed finops pack)
  fallback: skills/iac-cost-scan/SKILL.md

- name: k8s-audit
  kind: skill
  triggers: { k8s_detected: true }
  sections: [stops, checks, output]
  fallback: skills/k8s-audit/SKILL.md

- name: network-exposure-audit
  kind: skill
  triggers:
    terraform_detected: true
    OR_grep_evidence: "resource\\s+\"(aws_(vpc|subnet|network_acl|route_table|vpc_endpoint|vpc_peering_connection)|google_compute_(network|subnetwork)|azurerm_(virtual_network|private_endpoint)|digitalocean_(vpc|kubernetes_cluster))\"|--(cluster-subnet|service-subnet|pod-network-cidr|service-cidr)\\b|^\\s*(podSubnet|serviceSubnet):"
  extracts_from: _extracted-codebase.md § Infra (VPCs, subnets, NACLs, routes, NAT, endpoints, peering/TGW/VPN; cluster pod and service ranges incl. runbook create lines; IPv6 switches; managed-service hostnames)
  fallback: skills/network-exposure-audit/SKILL.md

- name: dns-tls-lifecycle-scan
  kind: skill
  triggers:
    dockerfile_or_k8s_or_terraform_detected: true
    OR_grep_evidence: "resource\\s+\"(aws_route53_(zone|record)|cloudflare_(record|dns_record)|google_dns_record_set|azurerm_dns_\\w+_record|digitalocean_record|aws_acm_certificate)\"|^kind:\\s*(Certificate|ClusterIssuer|Issuer)\\b|cert-manager\\.io/|^\\s*(on_demand_tls|acme_ca)\\b|\\bcertResolver\\b|^\\s*ssl_certificate\\s"
  extracts_from: _extracted-codebase.md § Infra (DNS zones and records incl. runbook record lines, certificate sources per env, ACME CA and solver, CAA and DNSSEC resources, expiry alert rules and probes)
  fallback: skills/dns-tls-lifecycle-scan/SKILL.md

- name: admission-policy
  kind: skill
  triggers: { grep_evidence: "kyverno|gatekeeper|ClusterImagePolicy|ValidatingAdmissionPolicy|cosign|policy-controller|PodSecurity" }
  extracts_from: _extracted-codebase.md § "Infra" (admission engine + registry + CI OIDC identity)
  fallback: skills/admission-policy/SKILL.md

- name: multi-region
  kind: pattern
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  sections: [hard_rule, project_specific_block, does_it_pay, three_shapes, each_kind_of_store, example, dr_drill_cadence]
  fallback: ai-patterns/multi-region.md

- name: cost-audit
  kind: command
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  sections: [scope, three_claims, look, halts_before_writing, report]
  fallback: commands/cost-audit.md

- name: provision-tier
  kind: command
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  sections: [facts, who_writes, what_it_must_hold, check_before_the_apply, output]
  fallback: commands/provision-tier.md

- name: audit-iam
  kind: command
  triggers: { dockerfile_or_k8s_or_terraform_detected: true }
  sections: [scope, look, before_writing, report]
  fallback: commands/audit-iam.md

- name: tf-plan-review
  kind: skill
  triggers: { terraform_detected: true }
  sections: [stops, read_the_plan, judge_each_change, check_around_the_plan, output]
  fallback: skills/tf-plan-review/SKILL.md

- name: iac-lifecycle-scan
  kind: skill
  triggers:
    terraform_detected: true
    OR_grep_evidence: "AWSTemplateFormatVersion|Transform:\\s*AWS::Serverless|aws-cdk-lib|@pulumi/|RemovalPolicy\\.|reclaimPolicy:\\s*Delete"
  extracts_from: _extracted-codebase.md § Infra (IaC roots and the env each deploys, engine and provider versions, module defaults that reach prod, stateful resources, committed or CI plan JSON)
  fallback: skills/iac-lifecycle-scan/SKILL.md

- name: iac-state-scan
  kind: skill
  triggers:
    terraform_detected: true
    OR_grep_evidence: "^\\s*backend\\s+\"|remote_state\\s*\\{|Pulumi\\.ya?ml|helm\\s+(upgrade|install)\\b|targetRevision:|kind:\\s*HelmRelease"
  extracts_from: _extracted-codebase.md § Infra (backends and lock settings, version pins and lock files, CI plan/apply steps, workspaces per env, k8s-render-scan § 0 platform inventory)
  fallback: skills/iac-state-scan/SKILL.md

- name: dr-audit
  kind: skill
  triggers:
    stateful_store_detected: true
    OR_grep_evidence: "\\b(pg_dump|mysqldump|velero|pgbackrest|wal-g|restic|borg)\\b|backup_retention_period|point_in_time_recovery|postgresql\\.cnpg\\.io/|doctl\\s+databases\\s+create"
  extracts_from: _extracted-codebase.md § Infra (stateful stores from IaC, renders and runbook create lines; backup jobs and their destinations; the app's file bucket; declared RPO/RTO; restore drill records)
  fallback: skills/dr-audit/SKILL.md
```
