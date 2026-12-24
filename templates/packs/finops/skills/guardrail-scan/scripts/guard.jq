def mods($p): {p: $p, m: .}, ((.module_calls // {}) | to_entries[] | .key as $k | .value.module // empty | mods($p + "module." + $k + "."));
def refs($e): [$e | .. | objects | .references? // empty | .[]];
def unk($u; $i; $k): ($u.notification? // [] | .[$i]? // {} | .[$k]? // false) | . == true or (type == "array" and any(.[]; . == true));
[.configuration.root_module // {} | mods("") | .p as $p | (.m.resources // [])[] | . + {pfx: $p}] as $cfg
| [.resource_changes[]? | select(.change.after != null and (.change.actions | index("delete") | not)) | {t: .type, a: .address, v: .change.after, u: (.change.after_unknown // {})}] as $r
| ([$cfg[] | select(.type == "aws_sns_topic_subscription") | .pfx as $p | refs(.expressions.topic_arn)[] | select(test("^aws_sns_topic\\.[^.]+$")) | $p + .] | unique) as $subd
| [$r[] | select(.t | test("^(aws_budgets_budget|google_billing_budget|azurerm_consumption_budget_\\w+)$"))] as $b
| ( if ($b | length) == 0 then "§1\tBG-1\t(this plan)\tno budget resource: cite the org-level budget (precedents § 9) or the runbook alert (§ 10), else Unconfirmed" else empty end ),
  ( $b[] | select(.t == "aws_budgets_budget") | . as $x | ($x.v.notification // []) as $n
    | ( if ($n | length) == 0 then "§3\tBG-3\t\($x.a)\tlimit \($x.v.limit_amount) \($x.v.limit_unit) \($x.v.time_unit): no notification block, nobody is told" else empty end ),
      ( if ($n | length) > 0 and ([$n[] | select(.notification_type == "FORECASTED")] | length) == 0 then "§2\tBG-2\t\($x.a)\tACTUAL only (thresholds \([$n[].threshold | tostring] | join(",")))" else empty end ),
      ( if ($n | length) > 0 and ([$n[] | select((.threshold // 100) < 100)] | length) == 0 then "§2\tBG-2\t\($x.a)\tno threshold below 100 %" else empty end ),
      ( $n | to_entries[] | .key as $i | .value | select(unk($x.u; $i; "subscriber_sns_topic_arns") or unk($x.u; $i; "subscriber_email_addresses") | not)
        | select(((.subscriber_email_addresses // []) | length) == 0 and ((.subscriber_sns_topic_arns // []) | length) == 0) | "§3\tBG-3\t\($x.a)\t\(.notification_type) at \(.threshold): no subscriber" ) ),
  ( $cfg[] | select(.type == "aws_budgets_budget") | .pfx as $p | .address as $ad | refs(.expressions.notification)[] | select(test("^aws_sns_topic\\.[^.]+$")) | . as $t | select([$subd[] | . == $p + $t] | any | not) | "§3\tBG-3\t\($p)\($ad)\tnotifies \($p)\(.) which no aws_sns_topic_subscription reads" ),
  ( $b[] | select(.t == "google_billing_budget") | . as $x
    | ( if ([($x.v.threshold_rules // [])[] | select((.spend_basis // "CURRENT_SPEND") == "FORECASTED_SPEND")] | length) == 0 then "§2\tBG-2\t\($x.a)\tno FORECASTED_SPEND threshold rule" else empty end ),
      ( ($x.v.all_updates_rule // [{}])[0] | select(((.monitoring_notification_channels // []) | length) == 0 and ((.pubsub_topic // "") == "") and (.disable_default_iam_recipients == true)) | "§3\tBG-3\t\($x.a)\tdefault recipients disabled and no channel or topic" ) ),
  ( [$r[] | select(.t == "aws_ce_anomaly_monitor")] as $m
    | if ($m | length) == 0 and ([$r[] | select(.t | startswith("aws_"))] | length) > 0 then "§4\tBG-4\t(this plan)\tno aws_ce_anomaly_monitor in an AWS plan: read the org-level account before reporting"
      else ($m[] | "§4\tBG-4\t\(.a)\tmonitor_type=\(.v.monitor_type) dimension=\(.v.monitor_dimension // "-") (read: per-service or total-only?)") end ),
  ( $r[] | select(.t == "aws_ce_anomaly_subscription") | "§4\tBG-4\t\(.a)\tthreshold_expression=\(.v.threshold_expression // [] | tostring) frequency=\(.v.frequency) (read: relative, or absolute and large?)" )
