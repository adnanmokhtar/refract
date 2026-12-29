#!/usr/bin/env bash
# k8s-render-scan.sh [root]: Helm, Kustomize and Argo faults the render shows
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:?render first (§ 0)}"; RS="${RS:-$SK/k8s-render-scan/scripts/render.sh}"
bash "$SK/k8s-render-scan/scripts/render-json.sh" "$SCAN"
command -v yq >/dev/null 2>&1 || { echo "NOT-RUN: groups 1, 3c and 3d need yq: read the values files and patches with the questions in SKILL.md"; yq() { return 1; }; }
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/.git/**' -g '!**/{testdata,__tests__,fixtures}/**' -g '!**/{docs,locales,i18n,translations}/**' -g '!ai/**')
KZ=(-g 'kustomization.y*ml' -g 'Kustomization')
J() { find "$SCAN" -maxdepth 1 -name 'render-*.json' -exec jq -c '.[]' {} +; }   # every rendered object, one per line, each with __src
# An object an HPA or a KEDA ScaledObject scales that still renders spec.replicas (2d, 3f and 4a share it).
HR='group_by(.__src.env)[] | . as $E | map(select(.kind == "HorizontalPodAutoscaler" or .kind == "ScaledObject")) as $A
  | $E[] | select(.spec.replicas != null) | . as $w | select(any($A[]; .spec.scaleTargetRef.name == $w.metadata.name
      and (.spec.scaleTargetRef.kind // "Deployment") == $w.kind and (.metadata.namespace // "") == ($w.metadata.namespace // "")))
  | "HPA-TARGET-REPLICAS\t\($w.__src.env)\t\($w.__src.origin)\t\($w.kind)/\($w.metadata.name) replicas \($w.spec.replicas)\t\($w.__src.file)"'

# 0. Context: failed or blocked renders, renderer stderr, CD targets (with the env each deploys).
echo '# 0 Context: failed or blocked renders, renderer stderr, CD targets (with the env each deploys).'
awk -F'\t' 'NR > 1 && $4 != 0' "$SCAN/render-ledger.tsv"; rg -n -i 'deprecat|error|warn' "$SCAN/render.err"; awk -F'\t' 'NR > 1' "$SCAN/cd-targets.tsv"

# 1. Helm values ↔ templates per chart × values file: the shallowest key no template reads (1a); a template path values.yaml
echo '# 1 Helm values ↔ templates per chart × values file: the shallowest key no template reads (1a); a template path va'
#    does not define (1b; `guarded` = behind default/required/if/with — a guarded ref beside a 1a key of a similar name is a typo pair).
rg --files . -g 'Chart.yaml' "${X[@]}" | while IFS= read -r ch; do C="$(dirname "$ch")"; [ -d "$C/templates" ] || continue
  rg -o -N --no-filename --pcre2 '\$?\.Values(?:\.[A-Za-z0-9_]+)+' "$C/templates" | sed 's/^\$//; s/^\.Values\.//' | sort -u > "$SCAN/.refs"
  sub="$(yq -r '[.dependencies[]? | (.alias // .name)] + ["global"] | join(" ")' "$ch")"
  find "$C" -maxdepth 1 -type f -name 'values*.y*ml' | sort | while IFS= read -r V; do
    yq -r '.. | select(tag != "!!map" and tag != "!!seq") | [(path | map(select(tag == "!!str")) | join(".")), line] | @tsv' "$V" 2>/dev/null |
      awk -F'\t' -v V="$V" -v sub_="$sub" 'BEGIN { n = split(sub_, s, " "); for (i = 1; i <= n; i++) skip[s[i]] = 1 }
        function read_(q,   k) { for (k in r) if (q == k || index(q, k ".") == 1 || index(k, q ".") == 1) return 1; return 0 }
        NR == FNR { r[$1] = 1; next } { n = split($1, a, "."); if (a[1] in skip || $1 == "") next; q = ""
          for (j = 1; j <= n; j++) { q = q (j > 1 ? "." : "") a[j]; if (!read_(q)) { if (!(q in seen)) print "1a K-HELM-VALUE-UNUSED\t" V ":" $2 "\t." q; seen[q] = 1; break } } }' "$SCAN/.refs" -; done
  while IFS= read -r ref; do [ "$(yq ".$ref" "$C/values.yaml" 2>/dev/null)" = null ] || continue
    rg -n -F ".Values.$ref" "$C/templates" | awk -v r="$ref" '{ g = ($0 ~ /(default|required|hasKey|if|with)[ (]/) ? "guarded" : "bare"; print "1b K-HELM-VALUE-UNDEFINED\t" $0 "\t." r " (" g ")" }'; done < "$SCAN/.refs"
done

# 2. Helm behaviour: lookup (2a); CRDs in crds/ (2b); hook objects with no delete policy (2c); replicas rendered beside an
echo '# 2 Helm behaviour: lookup (2a); CRDs in crds/ (2b); hook objects with no delete policy (2c); replicas rendered be'
#    autoscaler in a chart (2d); prod-critical values with no required/default (2e); Helm-4-renamed flags in deploy paths
#    (2f: --atomic, --force; a bare --wait is context for the Helm-major read); server-side apply in deploy paths (2g).
rg -n --pcre2 '\blookup\s+"' -g '**/templates/**' "${X[@]}" .
rg --files . -g '**/crds/*.y*ml' "${X[@]}" -g '!**/charts/*/charts/**'
rg -l --pcre2 '^\s*["\x27]?helm\.sh/hook["\x27]?\s*:' -g '**/templates/**' "${X[@]}" . | xargs -r rg --files-without-match 'helm\.sh/hook-delete-policy'
J | jq -rs "$HR" | awk -F'\t' '$3 == "chart" || $3 == "argo" { print "2d K-HELM-REPLICAS\t" $0 }'
rg -n --pcre2 '\.Values\.(?:image\.(?:tag|repository|digest)|\w*(?:[Hh]ost|[Dd]omain)s?)\b' -g '**/templates/**' "${X[@]}" . | rg -v --pcre2 '\b(required|default|if|with)\b'
awk -F'\t' 'NR > 1 && $2 == "helm" && $9 ~ /(^| )--(atomic|force|wait)( |=|$)/' "$SCAN/inventory-platform.tsv"
rg -n --pcre2 '\bhelm\s[^\n]*--(server-side|force-conflicts)\b|\bkubectl\s+apply\b[^\n]*--server-side\b' -g '*.{sh,bash,mk,yml,yaml,md}' -g 'Makefile' -g 'Justfile' "${X[@]}" .

# 3. Kustomize: commonLabels / includeSelectors (3a); generator hash off (3b); prefix/suffix not rewritten inside strings (3c);
echo '# 3 Kustomize: commonLabels / includeSelectors (3a); generator hash off (3b); prefix/suffix not rewritten inside s'
#    patch no-op, by deleting each patch on a COPY and comparing renders (3d); a container with no image, from an SMP patch that
#    named a container the base lacks (3e); spec.replicas on an autoscaled object in a Kustomize env (3f).
rg -n --pcre2 '^commonLabels:|^\s*includeSelectors:\s*true\b' "${KZ[@]}" "${X[@]}" .
rg -n --pcre2 '\bdisableNameSuffixHash:\s*true\b' "${KZ[@]}" "${X[@]}" .
rg -l --pcre2 '^name(Prefix|Suffix):\s*\S' "${KZ[@]}" "${X[@]}" . | while IFS= read -r k; do e="$(dirname "${k#./}" | sed 's#/#__#g; s#[^A-Za-z0-9_.-]#-#g')"
  jq -r --arg p "$(yq -r '.namePrefix // ""' "$k")" --arg s "$(yq -r '.nameSuffix // ""' "$k")" '
    [.[] | select(.kind == "Service") | .metadata.name | ltrimstr($p) | rtrimstr($s)] as $base | .[] | . as $o
    | [paths(type == "string")][] | . as $pp | select(.[0] != "__src" and (.[0] != "metadata" or .[1] == "annotations") and (index("selector") | not)
        and (index("labels") | not) and (.[-1] | tostring | test("[Nn]ame$") | not))
    | ($o | getpath($pp)) as $v | $base[] as $b | select($v | test("(^|//|@)" + $b + "([:/.]|$)"))
    | "3c K-KZ-NAMEPREFIX\t\($o.__src.env)\t\($o.kind)/\($o.metadata.name) \($pp | map(tostring) | join(".")) = \($v)\t\($o.__src.file)"' "$SCAN/render-$e.json"; done
rg --files . "${KZ[@]}" "${X[@]}" | cut -d/ -f2 | sort -u | while IFS= read -r top; do mkdir -p "$SCAN/kzcopy"; cp -R "./$top" "$SCAN/kzcopy/" && chmod -R u+w "$SCAN/kzcopy/$top"; done
rg --files . "${KZ[@]}" "${X[@]}" | while IFS= read -r k; do d="$(dirname "$k")"; full="$(kustomize build "$d" 2>/dev/null | cksum)"
  [ "$(kustomize build "$SCAN/kzcopy/$d" 2>/dev/null | cksum)" = "$full" ] || { printf '3d blocked\t%s\tthe copy does not reproduce the render\n' "$k"; continue; }
  for fld in patches patchesStrategicMerge patchesJson6902; do n="$(yq ".$fld | length" "$k")"; i=0
    while [ "$i" -lt "${n:-0}" ]; do at="$(printf '.%s[%s]' "$fld" "$i")"   # never "$fld[$i]": zsh reads that as a subscript of $fld
      cp "$SCAN/kzcopy/$k" "$SCAN/kzcopy/$k.orig"; yq -i "del($at)" "$SCAN/kzcopy/$k"
      if cmp -s "$SCAN/kzcopy/$k" "$SCAN/kzcopy/$k.orig"; then printf '3d blocked\t%s\t%s was not removed from the copy\n' "$k" "$at"
      elif [ "$(kustomize build "$SCAN/kzcopy/$d" 2>/dev/null | cksum)" = "$full" ]; then
        printf '3d K-KZ-PATCH-NOOP\t%s\t%s %s\n' "$k" "$at" "$(yq -o=json -I=0 "$at | (.target // .path // .)" "$k")"; fi
      mv "$SCAN/kzcopy/$k.orig" "$SCAN/kzcopy/$k"; i=$((i + 1)); done; done; done
J | jq -r 'select(.kind | IN("Deployment","StatefulSet","DaemonSet","Job","CronJob","Rollout","Pod")) | . as $w
  | (if .kind == "CronJob" then .spec.jobTemplate.spec.template.spec elif .kind == "Pod" then .spec else .spec.template.spec end) as $p
  | (($p.containers // []) + ($p.initContainers // []))[] | select(.image == null or .image == "")
  | "3e K-KZ-PHANTOM\t\($w.__src.env)\t\($w.kind)/\($w.metadata.name) container \(.name) has no image\t\($w.__src.file)"'
J | jq -rs "$HR" | awk -F'\t' '$3 == "base" || $3 == "overlay" { print "3f K-KZ-REPLICAS-HPA\t" $0 }'

# 4. GitOps spec, per CD target whose env this repo renders: selfHeal × the HR join with no RespectIgnoreDifferences (4a);
echo '# 4 GitOps spec, per CD target whose env this repo renders: selfHeal × the HR join with no RespectIgnoreDifference'
#    prune over stateful kinds with no Prune=false (4b); CRDs / Namespaces / migration Jobs with no wave or hook (4c);
#    ignoreDifferences over all of /spec (4d).
awk -F'\t' 'NR > 1 && $NF != "-"' "$SCAN/cd-targets.tsv" | while IFS="$(printf '\t')" read -r kd nn _s _p _r _v _d sync _f env; do E="$SCAN/render-$env.json"
  case "$sync" in *selfHeal=true*) case "$sync" in *RespectIgnoreDifferences=true*) ;; *) jq -c '.[]' "$E" | jq -rs "$HR" | sed "s#^#4a K-GITOPS-REPLICAS $kd/$nn\t#" ;; esac ;; esac
  case "$sync" in *prune=true*) jq -r '.[] | select(.kind | IN("PersistentVolumeClaim","Namespace","StatefulSet","CustomResourceDefinition"))
    | select((.metadata.annotations // {}) | ((.["argocd.argoproj.io/sync-options"] // "") | test("Prune=false")) or .["kustomize.toolkit.fluxcd.io/prune"] == "disabled" | not)
    | "4b K-GITOPS-PRUNE\t\(.__src.env)\t\(.kind)/\(.metadata.name)\t\(.__src.file)"' "$E" ;; esac
  jq -r --arg t "$kd/$nn" 'select(any(.[]; .kind == "CustomResourceDefinition" or .kind == "Namespace" or (.kind == "Job" and (.metadata.name | test("migrat")))))
    | select(all(.[]; (.metadata.annotations // {}) | has("argocd.argoproj.io/sync-wave") or has("argocd.argoproj.io/hook") or has("helm.sh/hook") | not))
    | "4c K-GITOPS-WAVES\t\($t)\t\(map(select(.kind == "CustomResourceDefinition" or .kind == "Namespace" or .kind == "Job") | "\(.kind)/\(.metadata.name)") | join(","))"' "$E"
done
rg -n --pcre2 '^\s*-?\s*["\x27]?(/spec|\.spec(\.template)?)["\x27]?\s*$' -g '*.y*ml' "${X[@]}" .

# 5. Selector mutation, base → head: render the base ref from `git archive` (reads objects only; no worktree), then compare every
echo '# 5 Selector mutation, base → head: render the base ref from `git archive` (reads objects only; no worktree), then'
#    workload's spec.selector by kind/namespace/name. A Service whose selector moved with it is the half that applies first.
BASE="${BASE:-$(git merge-base HEAD origin/main 2>/dev/null)}"; mkdir -p "$SCAN/base-tree"
[ -n "$BASE" ] && awk -F'\t' 'NR > 1 { split($6, a, "/"); print a[1] }' "$SCAN/render-ledger.tsv" | sort -u | xargs git archive "$BASE" -- | tar -x -C "$SCAN/base-tree" \
  && bash "$RS" "$SCAN/base-tree" --out="$SCAN/base" --quiet; [ -d "$SCAN/base" ] &&
find "$SCAN/base" -maxdepth 1 -name 'render-*.json' -exec jq -c '.[]' {} + | jq -s 'map({key: "\(.kind)/\(.metadata.namespace // "-")/\(.metadata.name)", value: .spec.selector}) | from_entries' > "$SCAN/base/selectors.json" &&
J | jq -r --slurpfile B "$SCAN/base/selectors.json" '"\(.kind)/\(.metadata.namespace // "-")/\(.metadata.name)" as $k
  | select(.kind | IN("Deployment","StatefulSet","DaemonSet","Service")) | select($B[0] | has($k)) | select($B[0][$k] != .spec.selector)
  | "5 \(if .kind == "Service" then "service-selector-moved" else "K-SELECTOR-MUTATION" end)\t\(.__src.env)\t\($k)\t\($B[0][$k] | tojson) -> \(.spec.selector | tojson)\t\(.__src.file)"'
