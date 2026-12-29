#!/usr/bin/env bash
# iac-cost-scan.sh [root]: what the infrastructure code buys that nobody uses
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/iac-cost.XXXXXX")}"; IL="${IL:-$SK/iac-lifecycle-scan/scripts}"; ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/.terraform/**' -g '!**/cdk.out/**' -g '!**/vendor/**' -g '!**/.git/**'
   -g '!**/{test,tests,testdata,__tests__,fixtures,examples,example}/**' -g '!**/*_test.go' -g '!**/*.{spec,test}.*' -g '!**/{locales,i18n,translations}/**')
TF=(-g '*.{tf,tofu}' "${X[@]}"); IAC=(-g '*.{tf,tofu,tfvars,y*ml,json,template}' "${X[@]}" -g '!**/{package,package-lock,tsconfig,composer}*.json' -g '!*.lock')
DOC=(-g '*.{md,mdx,sh,mk}' -g 'Makefile' "${X[@]}" -g '!**/CHANGELOG.md')       # runbooks ARE read for create lines
lacks(){ rg --files "${TF[@]}" "${ROOTS[@]}" | xargs -r awk -v T="$1" -v NEED="$2" -f "$IL/blocks.awk"; }

# 0. Resources a runbook creates: size slugs, node counts, autoscale bounds.
echo '# 0 Resources a runbook creates: size slugs, node counts, autoscale bounds.'
rg -n --pcre2 "${DOC[@]}" '\b(doctl\s+(kubernetes\s+cluster|databases|compute\s+(droplet|volume|load-balancer|cdn)|databases\s+replica)\s+create|aws\s+\w+\s+(create|run-instances)\b|gcloud\s+\S+(\s+\S+)?\s+create|az\s+\S+(\s+\S+)?\s+create|hcloud\s+\S+\s+create)\b' "${ROOTS[@]}"
# 1. NAT gateways, their mode, and gateway endpoints (N4).  2. Cross-zone switches and zone pinning.
echo '# 1 NAT gateways, their mode, and gateway endpoints (N4).  2. Cross-zone switches and zone pinning.'
rg -n --pcre2 "${TF[@]}" '^\s*resource\s+"(aws_nat_gateway|aws_vpc_endpoint|google_compute_router_nat|azurerm_nat_gateway)"|^\s*(availability_mode|vpc_endpoint_type)\s*=' "${ROOTS[@]}"
rg -n --pcre2 "${IAC[@]}" '^\s*(cross_zone_load_balancing|enable_cross_zone_load_balancing|load_balancing_cross_zone_enabled)\s*=\s*true|^\s*client\.rack\b|\bpreferred_availability_zones?\s*=' "${ROOTS[@]}"
# 3. Cloud log sinks and their retention (Loki/Prometheus retention_period is observability's, deliberately not matched).
echo '# 3 Cloud log sinks and their retention (Loki/Prometheus retention_period is observabilitys, deliberately not mat'
rg -n --pcre2 "${IAC[@]}" '^\s*(retention_in_days|RetentionInDays|retention_days|log_group_class|retentionInDays|logRetentionInDays)\s*[=:]|^\s*resource\s+"(aws_cloudwatch_log_group|aws_flow_log|google_logging_project_bucket_config|azurerm_log_analytics_workspace)"|enabled_cloudwatch_logs_exports|awslogs-create-group' "${ROOTS[@]}"
lacks 'aws_cloudwatch_log_group' 'retention_in_days *= *[1-9]'
# 4. Volume and storage classes (an omitted aws_ebs_volume type is gp2).  5. Addresses and volumes to join against their attachments.
echo '# 4 Volume and storage classes (an omitted aws_ebs_volume type is gp2).  5. Addresses and volumes to join against '
rg -n --pcre2 "${IAC[@]}" '^\s*(type|storage_type|volume_type|VolumeType|StorageType)\s*[=:]\s*["\x27]?(gp2|io1|io2|standard)\b|^\s*(iops|Iops)\s*[=:]\s*\d\d\d\d+' "${ROOTS[@]}"
lacks 'aws_ebs_volume' 'type *= *"(gp3|st1|sc1)"'
rg -n --pcre2 "${TF[@]}" '^\s*resource\s+"(aws_eip|aws_eip_association|google_compute_address|azurerm_public_ip|digitalocean_reserved_ip|aws_ebs_volume|aws_volume_attachment)"' "${ROOTS[@]}"
# 6. Large or previous-generation classes (candidates only).  7. Lifecycle rules.
echo '# 6 Large or previous-generation classes (candidates only).  7. Lifecycle rules.'
rg -n --pcre2 "${IAC[@]}" '^\s*(instance_type|instance_class|node_type|machine_type|InstanceType|DBInstanceClass)\s*[=:]\s*["\x27]?(\S*\.(\d+)?(8|12|16|24|32|48|56|64|96|112)xlarge|(m4|m5|c4|c5|r4|r5|t2)\.\w+|db\.(m5|r5|t2)\.\w+|\S+-highmem-(32|48|64|80|96))\b' "${ROOTS[@]}"
rg -n --pcre2 "${TF[@]}" '^\s*resource\s+"(aws_s3_bucket_lifecycle_configuration|aws_s3_bucket_versioning|google_storage_bucket|azurerm_storage_management_policy)"|^\s*(noncurrent_version_expiration|abort_incomplete_multipart_upload|lifecycle_rule|transition)\b' "${ROOTS[@]}"
# 8. Every autoscaler ceiling, IaC and manifests (a runbook's max-nodes is in grep 0).
echo '# 8 Every autoscaler ceiling, IaC and manifests (a runbooks max-nodes is in grep 0).'
rg -n --pcre2 "${IAC[@]}" '^\s*(max_size|MaxSize|max_capacity|MaxCapacity|max_instance_count|max_node_count|max_nodes|maxReplicas|maxReplicaCount|maximum_instance_count|app_scale_limit|reserved_concurrent_executions|maximum_concurrency)\s*[=:]|autoscaling\.knative\.dev/maxScale' "${ROOTS[@]}"
# 9. Resolution and detailed monitoring.  10. DynamoDB capacity.  11. Load balancers.  12. Budgets.  13. Engine versions.
echo '# 9 Resolution and detailed monitoring.  10. DynamoDB capacity.  11. Load balancers.  12. Budgets.  13. Engine ver'
rg -n --pcre2 "${IAC[@]}" '^\s*(period|Period)\s*[=:]\s*["\x27]?(10|30)\b|^\s*(monitoring|detailed_monitoring|Monitoring)\s*[=:]\s*true\b|^\s*(storage_resolution|StorageResolution)\s*[=:]\s*1\b' "${ROOTS[@]}"
rg -n --pcre2 "${IAC[@]}" '^\s*(billing_mode|BillingMode)\s*[=:]\s*["\x27]?PROVISIONED|^\s*(read_capacity|write_capacity|ReadCapacityUnits|WriteCapacityUnits)\s*[=:]\s*\d\d\d+' "${ROOTS[@]}"
lacks 'aws_dynamodb_table' 'billing_mode *= *"PAY_PER_REQUEST"'
rg -n --pcre2 "${IAC[@]}" '^\s*resource\s+"(aws_lb|aws_alb|aws_elb|google_compute_forwarding_rule|azurerm_lb|digitalocean_loadbalancer)"|^\s*type:\s*LoadBalancer\b|^\s*Type:\s*["\x27]?AWS::ElasticLoadBalancingV2::LoadBalancer' "${ROOTS[@]}"
rg -n --pcre2 "${IAC[@]}" '^\s*resource\s+"(aws_budgets_budget|aws_ce_anomaly_(monitor|subscription)|google_billing_budget|azurerm_consumption_budget_\w+)"|^\s*Type:\s*["\x27]?AWS::(Budgets::Budget|CE::AnomalyMonitor)' "${ROOTS[@]}"
rg -n --pcre2 "${IAC[@]}" '^\s*(engine_version|EngineVersion|database_version|engine_lifecycle_support|EngineLifecycleSupport)\s*[=:]' "${ROOTS[@]}"
# DO. DigitalOcean shapes a provider default decides (§ 5, § 6, § 8): the DOKS HA control plane, managed-database storage
#     autoscale (no ceiling attribute), and the cluster's associated load balancers and volumes on destroy.
rg -n --pcre2 "${TF[@]}" '^\s*resource\s+"digitalocean_(kubernetes_cluster|database_cluster)"|^\s*(ha|storage_autoscale\w*|destroy_all_associated_resources)\s*=' "${ROOTS[@]}"
lacks 'digitalocean_kubernetes_cluster' 'ha *= *(true|false)'
lacks 'digitalocean_kubernetes_cluster' 'destroy_all_associated_resources *= *true'
# The offline plan (iac-lifecycle-scan "Plan lane"), then every autoscaler ceiling in the render.
if [ -f "$SCAN/plan.json" ]; then jq -r -f "$SK/iac-cost-scan/scripts/cost.jq" "$SCAN/plan.json"; else echo "NOT-RUN: plan rows (no plan.json in SCAN)"; fi
 for f in "$SCAN"/render-*.json; do [ -f "$f" ] && { echo "== $f"; jq -r -f "$SK/iac-cost-scan/scripts/ceiling.jq" "$f"; }; done
