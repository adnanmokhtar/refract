.[] | select(.kind | IN("Deployment", "StatefulSet", "DaemonSet", "Job", "CronJob", "Rollout", "Namespace"))
| (if .kind == "Namespace" then .metadata.labels elif .kind == "CronJob" then .spec.jobTemplate.spec.template.metadata.labels else .spec.template.metadata.labels end // {}) as $l
| "\(.kind)/\(.metadata.namespace // "-")/\(.metadata.name)" as $id | [$req[] | select(. as $q | $l | has($q) | not)] as $m
| ( if ($m | length) > 0 then "§3\tTG-3\t\($id)\tmissing \($m | join(","))\(if .kind != "Namespace" and ((.metadata.labels // {}) | has($m[0])) then " (on the workload metadata only: cost tools read the pod template)" else "" end)" else empty end ),
  ( $allowed | to_entries[] | . as $e | select($l[$e.key] != null and ($e.value | index($l[$e.key]) | not)) | "§2\tTG-2\t\($id)\t\($e.key)=\($l[$e.key]) not in [\($e.value | join(","))]" )
