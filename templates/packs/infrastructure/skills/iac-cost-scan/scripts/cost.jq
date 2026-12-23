# cost.jq: read by iac-cost-scan.sh. One tab-separated candidate row per hit: section, class, address, detail.
def mods($p): {p: $p, m: .}, ((.module_calls // {}) | to_entries[] | .key as $k | .value.module // empty | mods($p + "module." + $k + "."));
def refs: [.expressions | .. | objects | .references? // empty | .[]];
def n($re): [.[] | select(.t | test($re))] | length;
[.configuration.root_module // {} | mods("") | .p as $p | (.m.resources // [])[] | . + {pfx: $p}] as $cfg
| [.resource_changes[]? | select(.change.after != null and (.change.actions | index("delete") | not)) | {t: .type, a: .address, v: .change.after}] as $r
| ([$cfg[] | select(.type | test("^aws_(nat_gateway|eip_association|instance|network_interface)$")) | .pfx as $p | refs[] | select(test("^aws_eip\\.[^.\\[]+$")) | $p + .] | unique) as $eipused
| ([$r[] | select(.t == "aws_cloudwatch_log_group") | .v.name // empty]) as $lg
| ($r | n("^aws_nat_gateway$")) as $nat | ($r | n("^(aws_lb|aws_alb|aws_elb)$")) as $lb
| ( if $nat > 0 then "§1\tCOST-01\t\($nat) × aws_nat_gateway\t\($nat) × NAT-hours × 730 h + GB processed; gateway endpoints: \([$r[] | select(.t == "aws_vpc_endpoint" and .v.vpc_endpoint_type == "Gateway")] | length) (N4)" else empty end ),
  ( $r[] | select(.t == "aws_cloudwatch_log_group" and (.v.retention_in_days // 0) == 0) | "§3\tCOST-03\t\(.a)\tretention_in_days=0 (never expires): stored GB × GB-month, growing every month" ),
  ( $r[] | select(.t == "aws_lambda_function" and (.v.function_name // null) != null) | .v.function_name as $f | select(($lg | index("/aws/lambda/" + $f)) | not)
    | select(((.v.logging_config // [{}])[0].log_group // null) == null) | "§3\tCOST-03\t\(.a)\tno declared /aws/lambda/\($f): the platform creates it with no retention" ),
  ( $r[] | select(.t == "aws_ebs_volume" and (.v.type // "gp2") == "gp2") | "§4\tCOST-04\t\(.a)\tgp2\(if .v.type == null then " (provider default)" else "" end): \(.v.size // "?") GB × GB-month" ),
  ( $r[] | select(.t == "aws_db_instance" and ((.v.storage_type // "gp2") | test("^(gp2|io1)$"))) | "§4\tCOST-04\t\(.a)\tstorage_type=\(.v.storage_type // "gp2 (default)"): \(.v.allocated_storage // "?") GB × GB-month\(if .v.iops then " + \(.v.iops) IOPS × month" else "" end)" ),
  ( $r[] | select(.t == "aws_eip") | (.a | sub("\\[.*\\]$"; "")) as $b | select((.v.instance // null) == null and (.v.network_interface // null) == null and (($eipused | index($b)) | not)) | "§5\tCOST-05\t\(.a)\tno instance, ENI, association or NAT allocation: 1 × public-IPv4-hours × 730 h" ),
  ( $r[] | select(.t == "aws_autoscaling_group") | "§8\tCOST-08\t\(.a)\tmax_size=\(.v.max_size): \(.v.max_size) × <launch template instance type> × 730 h at the ceiling" ),
  ( $r[] | select(.t == "google_cloud_run_v2_service" and ((.v.template[0].scaling[0].max_instance_count // 0) == 0)) | "§8\tCOST-08\t\(.a)\tmax_instance_count unset (100 per revision): 100 × instance size × hours at the ceiling" ),
  ( $r[] | select(.t == "aws_dynamodb_table" and (.v.billing_mode // "PROVISIONED") == "PROVISIONED") | "§10\tCOST-10\t\(.a)\tPROVISIONED read=\(.v.read_capacity) write=\(.v.write_capacity): RCU-hours and WCU-hours × 730 h, whatever the traffic" ),
  ( if $lb > 0 then "§11\tCOST-11\t\($lb) × load balancer\teach × LB-hours × 730 h + capacity units" else empty end ),
  ( if ($r | n("^(aws_budgets_budget|aws_ce_anomaly_monitor|google_billing_budget|azurerm_consumption_budget_\\w+)$")) == 0 then "§12\tCOST-12\t(this plan)\tno budget or anomaly monitor: read the org-level account before reporting" else empty end )
