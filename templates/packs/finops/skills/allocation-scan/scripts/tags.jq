[.resource_changes[]? | select(.mode != "data" and .change.after != null and (.change.actions | index("delete") | not))
  | {a: .address, t: .type, tags: (.change.after.tags_all // .change.after.effective_labels // .change.after.labels // .change.after.tags // null)}] as $r
| ($r | map(select(.tags != null)) | length) as $taggable
| "§1\tTG-1\t(this plan)\t\($taggable) taggable resources of \($r | length) (types with no tags/labels attribute are listed by §1's read, not here)",
  ( $r[] | select(.tags != null) | . as $x | ($x.tags | keys) as $k
    | ( [$req[] | select(. as $q | $k | index($q) | not)] ) as $miss
    | ( [$miss[] | . as $q | $k[] | select(ascii_downcase == ($q | ascii_downcase))] ) as $variant
    | ( if ($miss | length) > ($variant | length) then "§1\tTG-1\t\($x.a)\tmissing \([$miss[] | select(. as $q | $variant | map(ascii_downcase) | index($q | ascii_downcase) | not)] | join(","))" else empty end ),
      ( if ($variant | length) > 0 then "§2\tTG-2\t\($x.a)\tkey case drift: \($variant | join(",")) for \($miss | join(","))" else empty end ),
      ( $allowed | to_entries[] | . as $e | select($x.tags[$e.key] != null and ($e.value | index($x.tags[$e.key]) | not)) | "§2\tTG-2\t\($x.a)\t\($e.key)=\($x.tags[$e.key]) not in [\($e.value | join(","))]" ) )
