#!/usr/bin/env bash
# allocation-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: allocation-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
#        REQ='["team"]' ALLOWED='{"env":["prod"]}' come from the project's policy · SCAN=<folder with plan*.json and render-*.json>
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../unit-cost-probe/scripts"
[ -f "$LIB/cost-lib.sh" ] || { echo 'NOT-RUN (the unit-cost-probe skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/cost-lib.sh" allocation-scan "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.venv,venv,.terraform,cdk.out}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/*.{spec,test}.*'
   -g '!**/{locales,i18n,translations}/**' -g '!**/{.git,.claude}/**' -g '!**/ai/audits/**')
# 0 the allocation policy: the pack's attribution file, a declared tag policy, tflint's missing-tags rule, an AWS tag policy
h '0a policy files'; rg --files -g '**/ai/finops/attribution.md' -g '**/{tag,tagging,label,labelling,labeling}-polic{y,ies}.*' "${X[@]}" "${ROOTS[@]}"; ck 0a $?
h '0b tag rules in lint or policy config'; rg -n --pcre2 '\baws_resource_missing_tags\b|"tag_key"\s*:|^\s*(required_tags|required_labels|mandatory_tags)\s*[=:]' -g '*.{hcl,json,yaml,yml,rego,tf}' "${X[@]}" "${ROOTS[@]}"; ck 0b $?
# 1 TG-1 per file: aws provider blocks (1a) vs default_tags (1b); taggable resources carrying tags/labels (1c);
h '1 AWS provider blocks per file'; rg -c --pcre2 '^\s*provider\s+"aws"' -g '*.{tf,tofu}' "${X[@]}" "${ROOTS[@]}"; ck 1a $?
h '1 default_tags per file'; rg -c --pcre2 '^\s*default_tags\s*\{' -g '*.{tf,tofu}' "${X[@]}" "${ROOTS[@]}"; ck 1b $?
h '1 tag lines per file'; rg -c --pcre2 '^\s*(tags|labels|tags_all|resource_labels)\s*=' -g '*.{tf,tofu}' "${X[@]}" "${ROOTS[@]}"; ck 1c $?
#   1d DigitalOcean: taggable types (droplet, volume, DOKS cluster and node pool, database cluster) with no top-level `tags`
h '1 DigitalOcean resources with no tags'; rg -l --pcre2 '^\s*resource\s+"digitalocean_(droplet|volume|kubernetes_cluster|kubernetes_node_pool|database_cluster)"' -g '*.{tf,tofu}' "${X[@]}" "${ROOTS[@]}" > "$OUT/D.txt"; ck 1d $?
[ -s "$OUT/D.txt" ] && tr '\n' '\0' < "$OUT/D.txt" | xargs -0 awk '
  FNR == 1 { d = 0; r = "" }
  { s = $0; gsub(/"([^"\\]|\\.)*"/, "\"\"", s); sub(/[ \t]*(#|\/\/).*$/, "", s) }
  d == 0 && $0 ~ /^[ \t]*resource[ \t]+"digitalocean_(droplet|volume|kubernetes_cluster|kubernetes_node_pool|database_cluster)"/ { r = FILENAME ":" FNR ": " $0; t = 0; op = 0 }
  r != "" && d == 1 && s ~ /^[ \t]*tags[ \t]*=/ { t = 1 }
  { o = s; n = gsub(/\{/, "", o); o = s; d += n - gsub(/\}/, "", o); if (d > 0) op = 1 }
  r != "" && op && d <= 0 { if (!t) print r "  (no tags)"; r = ""; d = 0 }'
# 2 TG-2 tag keys written in IaC (block or inline map), case-folded: two spellings of one key is the drift (counted, then read)
h '2 tag keys as written, counted'; rg -o --no-filename -N --pcre2 '(?:^\s*|[{,]\s*)"?\K(team|owner|env|environment|stage|service|app|application|project|cost[-_]?cent(er|re)|product|component)"?(?=\s*=\s*["\x27v$])' -i -g '*.{tf,tofu,tfvars}' "${X[@]}" "${ROOTS[@]}" | sort | uniq -c | sort -rn; ck 2 ${PIPESTATUS[0]}
# 3 TG-3 Kubernetes: label keys read INSIDE `labels:` blocks only (a key-name grep matches container `env:` lists);
#   3a the keys per manifest (block and flow style), 3b kustomize/Helm label transformers that stamp pod templates
h '3 label keys per manifest'; rg -l --pcre2 '^\s*kind:\s*(Deployment|StatefulSet|DaemonSet|CronJob|Job|Namespace|Rollout)\b' -g '*.{yaml,yml}' "${X[@]}" "${ROOTS[@]}" > "$OUT/K.txt"; ck 3a $?
[ -s "$OUT/K.txt" ] && tr '\n' '\0' < "$OUT/K.txt" | xargs -0 awk '
  function add(k) { gsub(/^[ "\x27]+|[ "\x27]+$/, "", k); if (k != "" && !((FILENAME, k) in seen)) { seen[FILENAME, k] = 1; keys[FILENAME] = keys[FILENAME] " " k } }
  FNR == 1 { inb = 0 }
  { match($0, /^ */); ind = RLENGTH }
  inb && ind <= bi && $0 !~ /^ *(#.*)?$/ { inb = 0 }
  inb && $0 ~ /^ *[A-Za-z0-9.\/_-]+:/ { k = $0; sub(/^ */, "", k); sub(/:.*/, "", k); add(k) }
  $0 ~ /^ *labels: *\{/ { s = $0; sub(/^[^{]*\{/, "", s); sub(/\}.*/, "", s); n = split(s, a, ","); for (i = 1; i <= n; i++) { sub(/:.*/, "", a[i]); add(a[i]) } }
  $0 ~ /^ *labels: *(#.*)?$/ { inb = 1; bi = ind }
  END { for (f in keys) print f ":" keys[f] }' | sort
h '3 label transformers and chart labels'; rg -n --pcre2 '^\s*(commonLabels|labels|includeTemplates|podLabels|extraLabels)\s*:' -g '**/kustomization.{yaml,yml}' -g '**/values*.{yaml,yml}' "${X[@]}" "${ROOTS[@]}"; ck 3b $?
# 4 TG-4 resources a runbook or script creates: continuation lines joined, then the create lines with no tag/project/label flag
#   (D: doctl by name, or held in a variable: `"$DO" compute droplet create`)
D='(\bdoctl|"?\$\{?\w+\}?"?)'
h '4 create lines with no tag, label or project'; rg -l --pcre2 '\b(doctl|gcloud|az|hcloud|aws)\s+\S|\$\{?\w+\}?"?\s+(kubernetes|databases|compute|spaces)\s' -g '*.{md,mdx,sh}' "${X[@]}" -g '!**/CHANGELOG.md' "${ROOTS[@]}" > "$OUT/R.txt"; ck 4 $?
[ -s "$OUT/R.txt" ] && tr '\n' '\0' < "$OUT/R.txt" | xargs -0 awk '{ if (sub(/\\[ \t]*$/, "")) { if (!s) s=FNR; b=b $0 " "; next } print FILENAME ":" (s ? s : FNR) ": " b $0; b=""; s=0 }' \
  | rg --pcre2 "$D"'\s+(kubernetes\s+cluster|databases(\s+replica)?|compute\s+(droplet|volume|load-balancer|cdn)|spaces)\s+create\b|\b(gcloud\s+\S+(\s+\S+)?\s+create|az\s+\S+(\s+\S+)?\s+create|hcloud\s+\S+\s+create|aws\s+\S+\s+(create-\S+|run-instances))\b' \
  | rg -v --pcre2 '\s--(tag-names?|tags?|labels?|project-id|project)\b|^[^:]+:\d+:\s*\|'   # table rows are prose: dropped
# plans and renders against the policy
h 'P plans and renders against the policy (tags.jq, labels.jq)'
PL=(); while IFS= read -r f; do PL+=("$f"); done < <({ rg -l '"resource_changes"' -g '*.json' -g '!**/node_modules/**' "${ROOTS[@]}"; [ -z "${SCAN:-}" ] || ls "$SCAN"/plan*.json; } 2>/dev/null | sort -u)
if [ -z "${REQ:-}" ]; then echo '   NOT-RUN: set REQ and ALLOWED from the policy file, never from your own idea of it'; RC=3
elif need jq; then A="${ALLOWED:-}"; [ -n "$A" ] || A='{}'
  for p in ${PL[@]+"${PL[@]}"}; do echo "== $p"; jq -r --argjson req "$REQ" --argjson allowed "$A" -f "$HERE/tags.jq" "$p" || RC=3; done
  for f in "${SCAN:-$OUT}"/render-*.json; do [ -f "$f" ] && { echo "== $f"; jq -r --argjson req "$REQ" --argjson allowed "$A" -f "$HERE/labels.jq" "$f" || RC=3; }; done
fi
exit $RC
