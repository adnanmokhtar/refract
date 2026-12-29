#!/usr/bin/env bash
# guardrail-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: guardrail-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
#        SCAN=<folder with plan*.json> adds plans made offline; plans kept in the repository are found by themselves
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../unit-cost-probe/scripts"
[ -f "$LIB/cost-lib.sh" ] || { echo 'NOT-RUN (the unit-cost-probe skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/cost-lib.sh" guardrail-scan "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,.terraform,cdk.out}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/*.{spec,test}.*'
   -g '!**/{locales,i18n,translations}/**' -g '!**/{.git,.claude}/**' -g '!**/ai/audits/**')
IAC=(-g '*.{tf,tofu,tfvars,yaml,yml,json,template,ts,py,go}' "${X[@]}" -g '!**/{package,package-lock,tsconfig,composer}*.json' -g '!**/*.lock')
DOC=(-g '*.{md,mdx,sh}' "${X[@]}" -g '!**/CHANGELOG.md')   # runbooks and ADRs ARE read (ai/runbooks included)
# 0 billing scopes: 0a IaC roots by provider, 0b CloudFormation/SAM, 0c Pulumi, 0d resources a runbook creates (CLI-only scopes)
h '0a provider blocks per file'; rg -c --pcre2 '^\s*provider\s+"(aws|google|google-beta|azurerm|digitalocean|hcloud|oci)"' -g '*.{tf,tofu}' "${X[@]}" "${ROOTS[@]}"; ck 0a $?
h '0b CloudFormation and SAM templates'; rg -l --pcre2 '^\s*AWSTemplateFormatVersion|^\s*Transform:\s*["\x27]?AWS::Serverless' -g '*.{yaml,yml,json,template}' "${X[@]}" "${ROOTS[@]}"; ck 0b $?
h '0c Pulumi projects'; rg --files -g '**/Pulumi*.yaml' "${X[@]}" "${ROOTS[@]}"; ck 0c $?
h '0d resources a runbook creates'; rg -n --pcre2 '(\bdoctl|"?\$\{?\w+\}?"?)\s+(kubernetes\s+cluster|databases|compute\s+(droplet|volume|load-balancer))\s+create\b|\b(gcloud\s+\S+(\s+\S+)?\s+create|az\s+\S+(\s+\S+)?\s+create|hcloud\s+\S+\s+create)\b' "${DOC[@]}" "${ROOTS[@]}"; ck 0d $?
# 1 BG-1 budgets as code (1a) and documentary alerts (1b: runbook/ADR lines naming a billing, budget or spend alert)
h '1 budgets in code'; rg -n --pcre2 '^\s*resource\s+"(aws_budgets_budget\w*|google_billing_budget|azurerm_consumption_budget_\w+|oci_budget_budget)"|AWS::Budgets::Budget\b|\bnew\s+aws\.budgets\.Budget\b|\baws\.budgets\.Budget\(|\bbudgets\.CfnBudget\b' "${IAC[@]}" "${ROOTS[@]}"; ck 1a $?
h '1 billing or spend alerts written in a runbook'; rg -n -i --pcre2 '\b(billing|spend|cost)\s+(alerts?|alarms?|notifications?|thresholds?|caps?)\b|(?<!latency )(?<!error )(?<!burn )\bbudget\s+(alerts?|alarms?|notifications?)\b' "${DOC[@]}" "${ROOTS[@]}"; ck 1b $?
# 2 BG-2 rule type and threshold · 3 BG-3 recipients: only in the files 1a found (the plan lane joins them exactly)
B=(); while IFS= read -r f; do B+=("$f"); done < <(rg -l --pcre2 '^\s*resource\s+"(aws_budgets_budget\w*|google_billing_budget|azurerm_consumption_budget_\w+)"|AWS::Budgets::Budget\b' "${IAC[@]}" "${ROOTS[@]}"); [ ${#B[@]} -gt 0 ] || B=("$OUT/none")
h '2 threshold and type of each budget rule'; rg -n --pcre2 '^\s*(notification|notification_type|threshold|threshold_type|comparison_operator|spend_basis|threshold_percent|NotificationType|Threshold)\s*[=:{]' "${B[@]}"; ck 2 $?
h '3 who a budget tells'; rg -n --pcre2 '^\s*(subscriber_email_addresses|subscriber_sns_topic_arns|monitoring_notification_channels|disable_default_iam_recipients|contact_emails|pubsub_topic|SubscriptionType|Address)\s*[=:]' "${B[@]}"; ck 3 $?
h '3 subscriptions and channels'; rg -n --pcre2 '^\s*resource\s+"(aws_sns_topic_subscription|google_monitoring_notification_channel)"' -g '*.{tf,tofu}' "${X[@]}" "${ROOTS[@]}"; ck 3b $?
# 4 BG-4 anomaly monitors and subscriptions
h '4 anomaly monitors and subscriptions'; rg -n --pcre2 '^\s*resource\s+"aws_ce_anomaly_(monitor|subscription)"|AWS::CE::Anomaly(Monitor|Subscription)\b|^\s*(monitor_type|monitor_dimension|threshold_expression)\b' "${IAC[@]}" "${ROOTS[@]}"; ck 4 $?
# 5 BG-5 pre-merge estimate: CI files (hidden dirs on purpose) that deploy IaC (5a) and that estimate it (5b)
CI=(--hidden -g '**/.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci.yml' -g '**/.circleci/config.yml' -g '**/{Jenkinsfile,azure-pipelines.yml,bitbucket-pipelines.yml,atlantis.yaml}' -g '!**/node_modules/**')
h '5 workflows that plan or apply infrastructure'; rg -n --pcre2 '\b(terraform|tofu|terragrunt)\s+(plan|apply)\b|\bpulumi\s+(preview|up)\b|\bcdk\s+(diff|deploy)\b|\bsam\s+deploy\b|hashicorp/setup-terraform|pulumi/actions' "${CI[@]}" "${ROOTS[@]}"; ck 5a $?
h '5 workflows that estimate cost'; rg -n --pcre2 '\binfracost\b|infracost/actions' "${CI[@]}" "${ROOTS[@]}"; ck 5b $?
# 6 BG-6 non-prod bounds: quotas (6a), off-hours schedules (6b), floors above zero (6c), preview TTL tags or destroy jobs (6d)
h '6 quotas, limit ranges and namespaces'; rg -n --pcre2 '^\s*kind:\s*(ResourceQuota|LimitRange|Namespace)\b' -g '*.{yaml,yml}' "${X[@]}" "${ROOTS[@]}"; ck 6a $?
h '6 off-hours schedules and scale to zero'; rg -n --pcre2 'downscaler/(uptime|downtime|default-uptime)|^\s*-?\s*type:\s*cron\b|\bscale[-_]to[-_]zero\b|^\s*min_instance_count\s*=\s*0\b' -g '*.{yaml,yml,tf,tofu}' "${X[@]}" "${ROOTS[@]}"; ck 6b $?
h '6 floors above zero'; rg -n --pcre2 '^\s*(min_size|min_nodes|min_node_count|minReplicas|minReplicaCount|min_capacity|min_instance_count)\s*[=:]\s*["\x27]?[1-9]' -g '*.{yaml,yml,tf,tofu,tfvars}' "${X[@]}" "${ROOTS[@]}"; ck 6c $?
h '6 end dates and destroy jobs'; rg -n --pcre2 '^\s*"?(TTL|ttl|[Ee]xpires?([_-]?([Aa]t|[Oo]n))?|[Ee]xpiry|[Dd]elete[_-]?[Aa]fter|[Dd]estroy[_-]?[Aa]fter)"?\s*=\s*"|\b(terraform|tofu)\s+destroy\b|\bpulumi\s+destroy\b' -g '*.{tf,tofu}' "${CI[@]}" "${X[@]}" "${ROOTS[@]}"; ck 6d $?
# 7 BG-7 suppressions: inhibit rules and silences in code (7a), cost or budget alerts commented out (7b)
h '7 inhibit rules and silences'; rg -n --pcre2 '^\s*inhibit_rules:|\bamtool\s+silence\s+add\b|^\s*"?endsAt"?\s*:|^\s*(snooze|mute|silence)[_-]?(until|ends?)\b' -g '*.{yaml,yml,sh,md}' "${X[@]}" "${ROOTS[@]}"; ck 7a $?
h '7 cost alerts commented out'; rg -n -i --pcre2 '^\s*(#|//)\s*(resource\s+"(aws_budgets_budget|aws_ce_anomaly_\w+|google_billing_budget)|-?\s*alert:\s*\w*(cost|budget|spend|billing))' -g '*.{tf,tofu,yaml,yml}' "${X[@]}" "${ROOTS[@]}"; ck 7b $?
# plans: exact rows for 1 to 4
h 'P plans read (guard.jq)'
PL=(); while IFS= read -r f; do PL+=("$f"); done < <({ rg -l '"resource_changes"' -g '*.json' -g '!**/node_modules/**' "${ROOTS[@]}"; [ -z "${SCAN:-}" ] || ls "$SCAN"/plan*.json; } 2>/dev/null | sort -u)
[ ${#PL[@]} -gt 0 ] || echo '   no plan: read the files above, the row is static'
[ ${#PL[@]} -eq 0 ] || need jq && for p in ${PL[@]+"${PL[@]}"}; do echo "== $p"; jq -r -f "$HERE/guard.jq" "$p" || RC=3; done
exit $RC
