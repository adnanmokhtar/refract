# ceiling.jq: read by iac-cost-scan.sh. One tab-separated candidate row per hit: section, class, address, detail.
def cpu: if . == null then 0 elif test("m$") then (.[:-1] | tonumber) / 1000 else tonumber end;
def mem: if . == null then 0 else capture("^(?<n>[0-9.]+)(?<u>[A-Za-z]*)$") as $c | ($c.n | tonumber) * ({"": 1, "Ki": 1024, "Mi": 1048576, "Gi": 1073741824, "K": 1000, "M": 1000000, "G": 1000000000}[$c.u] // 1) / 1048576 end;
def ns: .metadata.namespace // "-";
. as $all
| [$all[] | select(.kind | IN("Deployment", "StatefulSet", "Rollout")) | {k: "\(ns)/\(.metadata.name)", c: ([.spec.template.spec.containers[]?.resources.requests.cpu | cpu] | add // 0), m: ([.spec.template.spec.containers[]?.resources.requests.memory | mem] | add // 0)}] as $wl
| $all[] | select(.kind == "HorizontalPodAutoscaler" or .kind == "ScaledObject")
| (if .kind == "ScaledObject" then (.spec.maxReplicaCount // 100) else .spec.maxReplicas end) as $max
| "\(ns)/\(.spec.scaleTargetRef.name)" as $t | ($wl[] | select(.k == $t)) as $w
| "§8\tK-HPA-COST\t\(.kind)/\(ns)/\(.metadata.name)\tmax \($max)\(if .kind == "ScaledObject" and .spec.maxReplicaCount == null then " (KEDA default)" else "" end) × (cpu \($w.c), mem \($w.m) Mi) = cpu \($max * $w.c), mem \($max * $w.m / 1024 * 100 | round / 100) Gi requested at the ceiling"
