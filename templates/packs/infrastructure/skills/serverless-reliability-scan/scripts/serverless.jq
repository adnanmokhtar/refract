# serverless.jq: read by serverless-reliability-scan.sh. One tab-separated candidate row per hit: section, class, address, detail.
def mods($p): {p: $p, m: .}, ((.module_calls // {}) | to_entries[] | .key as $k | .value.module // empty | mods($p + "module." + $k + "."));
def lref: test("^aws_lambda_function\\.[^.]+$");
def refs: [.expressions | .. | objects | .references? // empty | .[]];
[.configuration.root_module // {} | mods("") | .p as $p | (.m.resources // [])[] | . + {addr: ($p + .address), pfx: $p}] as $cfg
| [.resource_changes[]? | select(.change.after != null) | {t: .type, a: .address, v: .change.after}] as $r
| ([$cfg[] | select(.type == "aws_sqs_queue") | .pfx as $p | (.expressions.redrive_policy.references // [])[] | select(test("^aws_sqs_queue\\.[^.]+$")) | $p + .] | unique) as $dlqs
| ([$cfg[] | select(.type == "aws_lambda_event_source_mapping") | .pfx as $p | (.expressions.function_name.references // [])[] | select(lref) | $p + .] | unique) as $esmfn
| ([$cfg[] | select(.type == "aws_sns_topic_subscription" or .type == "aws_cloudwatch_event_target" or .type == "aws_s3_bucket_notification"
      or (.type == "aws_lambda_permission" and ((.expressions.principal.constant_value // "") | test("^(s3|sns|events|scheduler)\\.amazonaws\\.com$"))))
    | .pfx as $p | refs[] | select(lref) | $p + .] | unique) as $async
| ([$cfg[] | select(.type == "aws_lambda_function_event_invoke_config") | .pfx as $p | refs[] | select(lref) | $p + .]
   + [$cfg[] | select(.type == "aws_lambda_function" and .expressions.dead_letter_config != null) | .addr] | unique) as $covered
| ( $cfg[] | select(.type == "aws_sqs_queue" and .expressions.redrive_policy == null) | select(.addr as $b | ($dlqs | index($b)) | not) | "§3\tDLQ\t\(.addr)\tno redrive_policy, and no queue names it as its DLQ" ),
  ( $async[] | . as $f | select(($covered | index($f)) | not) | "§3\tASYNC\t\($f)\tinvoked asynchronously (S3/SNS/EventBridge) with no on-failure destination or dead_letter_config" ),
  ( $r[] | select(.t == "aws_lambda_event_source_mapping") | select(((.v.function_response_types // []) | index("ReportBatchItemFailures")) | not) | "§4\tPARTIAL\t\(.a)\tfunction_response_types=\(.v.function_response_types // [] | tostring) batch_size=\(.v.batch_size // "default")" ),
  ( $r[] | select(.t == "aws_lambda_event_source_mapping" and (.v.starting_position // "") != "") | select((.v.maximum_retry_attempts // -1) == -1 or (.v.bisect_batch_on_function_error // false) == false or ((.v.destination_config // []) | length) == 0) | "§6\tRETRY\t\(.a)\tstream: maximum_retry_attempts=\(.v.maximum_retry_attempts // -1) bisect=\(.v.bisect_batch_on_function_error // false) destination=\((.v.destination_config // []) | length)" ),
  ( $r[] | select(.t == "aws_lambda_function" and (.v.reserved_concurrent_executions // -1) == 0) | "§5\tDISABLED\t\(.a)\treserved_concurrent_executions=0: the function never runs" ),
  ( $r[] | select(.t == "aws_lambda_function" and (.v.reserved_concurrent_executions // -1) == -1 and (.a as $b | ($esmfn | index($b)) != null)) | "§5\tCONC\t\(.a)\tqueue-driven and unreserved (-1): its ceiling is the account's regional pool" ),
  ( $r[] | select(.t == "aws_lambda_function" and (.v.timeout // 3) > 900) | "§2\tMI\t\(.a)\ttimeout=\(.v.timeout) > 900: valid only on Managed Instances (precedents § 24)" )
