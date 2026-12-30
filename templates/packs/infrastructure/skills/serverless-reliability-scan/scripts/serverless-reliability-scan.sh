#!/usr/bin/env bash
# serverless-reliability-scan.sh [root]: timeouts, queues, dead letters, retries and concurrency of functions
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/serverless.XXXXXX")}"; IL="${IL:-$SK/iac-lifecycle-scan/scripts}"; ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/.terraform/**' -g '!**/cdk.out/**' -g '!**/.serverless/**' -g '!**/.aws-sam/**' -g '!**/.wrangler/**' -g '!**/vendor/**' -g '!**/.git/**'
   -g '!**/{test,tests,testdata,__tests__,fixtures,examples,example}/**' -g '!**/*_test.go' -g '!**/*.{spec,test}.*' -g '!*.{md,mdx,lock,snap}' -g '!**/{docs,locales,i18n,translations}/**')
# Include globs first, exclusions last: ripgrep's LAST matching glob wins. G_* hold includes only; a multi-family search
# lists its G_* arrays and then "${X[@]}" "${XJ[@]}" once, so no family's exclusions come before another family's includes.
G_TF=(-g '*.{tf,tofu}'); G_CF=(-g '*.{yml,yaml,json,template}'); G_SF=(-g 'serverless.{yml,yaml,ts,js,json}' -g 'wrangler.{toml,json,jsonc}' -g 'host.json' -g 'function.json')
G_CODE=(-g '*.{ts,js,mjs,cjs,py,go,java,kt,cs,rb}'); XJ=(-g '!**/{package,package-lock,tsconfig,composer}*.json')
TF=("${G_TF[@]}" "${X[@]}"); CF=("${G_CF[@]}" "${X[@]}" "${XJ[@]}"); SF=("${G_SF[@]}" "${X[@]}"); CODE=("${G_CODE[@]}" "${X[@]}")
lacks(){ rg --files "${TF[@]}" "${ROOTS[@]}" | xargs -r awk -v T="$1" -v NEED="$2" -f "$IL/blocks.awk"; }
cfnlacks(){ rg -l --pcre2 "${CF[@]}" "Type:\s*[\"']?($1)\b" "${ROOTS[@]}" | xargs -r awk -v T="$1" -v NEED="$2" -v HAVE="${3:-.}" '
  function f(){ if (h != "" && b ~ ("Type:[ \t]*[^A-Za-z]?(" T ")([^A-Za-z:]|$)") && b ~ HAVE && b !~ NEED) print h; h = ""; b = "" }
  FNR == 1 { f() } { l = $0; sub(/[ \t]#.*/, "", l) }  /^  [A-Za-z0-9]+:[ \t]*(#.*)?$/ { f(); h = FILENAME ":" FNR ": " $1 }  /^[A-Za-z]/ { f() }
  h != "" { b = b "\n" l }  END { f() }'; }

# 0. Inventory: functions, queues, mappings, integrations per engine (TF · CFN/SAM · Serverless/wrangler/Azure · CDK/Pulumi source).
echo '# 0 Inventory: functions, queues, mappings, integrations per engine (TF · CFN/SAM · Serverless/wrangler/Azure · CD'
rg -n --pcre2 "${TF[@]}" '^\s*resource\s+"(aws_lambda_(function|event_source_mapping|function_event_invoke_config|permission)|aws_sqs_queue|aws_sns_topic_subscription|aws_cloudwatch_event_target|aws_pipes_pipe|aws_api_gateway_integration|aws_apigatewayv2_integration|google_cloud_run_v2_(service|job)|google_cloudfunctions2_function|google_pubsub_subscription|azurerm_(linux|windows)_function_app|azurerm_function_app_flex_consumption|azurerm_servicebus_(queue|subscription))"' "${ROOTS[@]}"
rg -n --pcre2 "${CF[@]}" '^\s*Type:\s*["\x27]?AWS::(Serverless::Function|Lambda::(Function|EventSourceMapping|EventInvokeConfig)|SQS::Queue|ApiGateway(V2)?::(Method|Integration))["\x27]?\s*$' "${ROOTS[@]}"
rg -n --pcre2 "${SF[@]}" '^\s*(functions|provider):\s*$|^\s*\[\[queues\.(consumers|producers)\]\]|"(consumers|producers)"\s*:|"(functionTimeout|extensions)"\s*:' "${ROOTS[@]}"
rg -n --pcre2 "${CODE[@]}" '\bnew\s+(lambda\.(Function|DockerImageFunction)|nodejs\.NodejsFunction|sqs\.Queue|lambdaEventSources\.\w+EventSource|aws\.lambda\.(Function|EventSourceMapping)|aws\.sqs\.Queue)\(' "${ROOTS[@]}"
# 1. Caller timeouts (API Gateway, Azure, Cloud Run). 2. Queue visibility, batching window, consumer timeout, Managed Instances.
echo '# 1 Caller timeouts (API Gateway, Azure, Cloud Run). 2. Queue visibility, batching window, consumer timeout, Manag'
rg -n --pcre2 "${G_TF[@]}" "${G_CF[@]}" "${G_SF[@]}" "${X[@]}" "${XJ[@]}" '^\s*(timeout_milliseconds|integration_timeout|TimeoutInMillis|timeoutInMillis)\b\s*[=:]|^\s*"functionTimeout"\s*:|^\s*timeout\s*=\s*"\d+s"' "${ROOTS[@]}"
rg -n --pcre2 "${TF[@]}" '^\s*(visibility_timeout_seconds|maximum_batching_window_in_seconds|ack_deadline_seconds|lock_duration|timeout)\s*=\s*\S|^\s*capacity_provider_config\s*\{' "${ROOTS[@]}"
rg -n --pcre2 "${G_CF[@]}" "${G_SF[@]}" "${X[@]}" "${XJ[@]}" '^\s*(VisibilityTimeout|MaximumBatchingWindowInSeconds|visibilityTimeout|maximumBatchingWindow|Timeout|timeout|max_batch_timeout|visibility_timeout_ms)\s*[=:]\s*["\x27]?\d+["\x27]?\s*$|^\s*CapacityProviderConfig:\s*$' "${ROOTS[@]}"
# 3. Dead-letter paths, and the queues and mappings that have none.
echo '# 3 Dead-letter paths, and the queues and mappings that have none.'
rg -n --pcre2 "${G_TF[@]}" "${G_CF[@]}" "${G_SF[@]}" "${X[@]}" "${XJ[@]}" '^\s*(redrive_policy|RedrivePolicy|redrivePolicy|dead_letter_config|DeadLetterConfig|deadLetterQueue|dead_letter_policy|dead_letter_queue|max_delivery_count|maxReceiveCount|on_failure|OnFailure|destination_config|DestinationConfig)\b' "${ROOTS[@]}"
lacks 'aws_sqs_queue' 'redrive_policy|redrive_allow_policy'; cfnlacks 'AWS::SQS::Queue' 'RedrivePolicy'
rg --files -g 'wrangler.toml' "${X[@]}" "${ROOTS[@]}" | xargs -r awk '/^[ \t]*\[/ { if (c && !d) print FILENAME ":" s ": consumer with no dead_letter_queue"; c = 0 } /^[ \t]*\[\[queues\.consumers\]\]/ { c = 1; d = 0; s = FNR } c && /^[ \t]*dead_letter_queue[ \t]*=/ { d = 1 } END { if (c && !d) print FILENAME ":" s ": consumer with no dead_letter_queue" }'
# 4. Partial batch: the IaC switch, its absence, and the handler half.
echo '# 4 Partial batch: the IaC switch, its absence, and the handler half.'
rg -n --pcre2 "${G_TF[@]}" "${G_CF[@]}" "${G_SF[@]}" "${G_CODE[@]}" "${X[@]}" "${XJ[@]}" '^\s*(function_response_types|FunctionResponseTypes|functionResponseType)\s*[=:]|\breportBatchItemFailures\s*:' "${ROOTS[@]}"
lacks 'aws_lambda_event_source_mapping' 'ReportBatchItemFailures'; cfnlacks 'AWS::Lambda::EventSourceMapping' 'FunctionResponseTypes'; cfnlacks 'AWS::Serverless::Function' 'FunctionResponseTypes' 'Type:[ \t]*(SQS|Kinesis|DynamoDB)'
rg -n --pcre2 "${CODE[@]}" '\bbatchItemFailures\b|\b(msg|message)\.(ack|retry)\(\)|\bbatch\.(ackAll|retryAll)\(\)' "${ROOTS[@]}"
# 5. Concurrency ceilings, and the functions and services with none.
echo '# 5 Concurrency ceilings, and the functions and services with none.'
rg -n --pcre2 "${G_TF[@]}" "${G_CF[@]}" "${G_SF[@]}" "${X[@]}" "${XJ[@]}" '^\s*(reserved_concurrent_executions|ReservedConcurrentExecutions|reservedConcurrency|maximum_concurrency|MaximumConcurrency|max_instance_count|max_instance_request_concurrency|app_scale_limit|maximum_instance_count|max_concurrency)\b\s*[=:]|autoscaling\.knative\.dev/maxScale|functionAppScaleLimit' "${ROOTS[@]}"
lacks 'aws_lambda_function' 'reserved_concurrent_executions'; lacks 'google_cloud_run_v2_service|google_cloud_run_service' 'max_instance_count|maxScale'
# 6. Retry knobs. 7. Warm capacity. 8. Memory. 9. Cloud Run concurrency and long timeouts, Pub/Sub push, Workers limits.
echo '# 6 Retry knobs. 7. Warm capacity. 8. Memory. 9. Cloud Run concurrency and long timeouts, Pub/Sub push, Workers li'
rg -n --pcre2 "${G_TF[@]}" "${G_CF[@]}" "${G_SF[@]}" "${X[@]}" "${XJ[@]}" '^\s*(maximum_retry_attempts|MaximumRetryAttempts|maximumRetryAttempts|bisect_batch_on_function_error|BisectBatchOnFunctionError|maximum_record_age_in_seconds|MaximumRecordAgeInSeconds|maximum_event_age_in_seconds|max_retries|retry_policy|starting_position|StartingPosition)\b\s*[=:{]' "${ROOTS[@]}"
rg -n --pcre2 "${G_TF[@]}" "${G_CF[@]}" "${G_SF[@]}" "${X[@]}" "${XJ[@]}" '^\s*(provisioned_concurrent_executions|ProvisionedConcurrentExecutions|provisionedConcurrency|snap_start|SnapStart|snapStart|min_instance_count|cpu_idle|always_ready|minimum_elastic_instance_count)\b\s*[=:{]|autoscaling\.knative\.dev/minScale|run\.googleapis\.com/cpu-throttling' "${ROOTS[@]}"
rg -n --pcre2 "${G_TF[@]}" "${G_CF[@]}" "${G_SF[@]}" "${X[@]}" "${XJ[@]}" '^\s*(memory_size|MemorySize|memorySize|instance_memory_in_mb)\b\s*[=:]\s*\d' "${ROOTS[@]}"
rg -n --pcre2 "${TF[@]}" '^\s*(max_instance_request_concurrency|ack_deadline_seconds)\s*=|^\s*push_config\s*\{|^\s*timeout\s*=\s*"(9\d\d|[1-9]\d\d\d+)s"' "${ROOTS[@]}"
rg -n --pcre2 "${SF[@]}" '^\s*cpu_ms\s*=|"cpu_ms"\s*:|^\s*\[limits\]|"functionTimeout"\s*:' "${ROOTS[@]}"
if [ -f "$SCAN/plan.json" ]; then jq -r -f "$IL/plan-joins.jq" "$SCAN/plan.json" | awk -F'\t' '$1 == "VIS" || $1 == "APIGW"'; jq -r -f "$SK/serverless-reliability-scan/scripts/serverless.jq" "$SCAN/plan.json"
else echo "NOT-RUN: plan rows (no plan.json in SCAN)"; fi
