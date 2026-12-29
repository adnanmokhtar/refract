#!/usr/bin/env bash
# progressive-delivery.sh [root] : canary gates and feature flags
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# A tool or lane that did not run prints NOT-RUN or blocked with the reason: that is never a clean result.
# Reads only; working files go to $SCAN (or a new folder under $TMPDIR). bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

X=(--hidden -g '!.git/**' -g '!**/node_modules/**' -g '!**/{dist,build,out,target,vendor,.venv,venv,__pycache__,coverage,.next,.nuxt,.output,.turbo,generated}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/*_test.go' -g '!**/test_*.py'
   -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock,svg,map}' -g '!**/{locales,i18n,migrations}/**')
CODE=(-g '*.{ts,tsx,js,jsx,mjs,cjs,vue,svelte,astro,py,go,rb,erb,java,kt,cs,php,ex,exs,rs}' -g '!*.d.ts')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(#|//|\*|/\*)')
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/delivery.XXXXXX")}"; echo "SCAN=$SCAN"
RENDERS() { find "$SCAN" -maxdepth 1 -name 'render-*.yaml' | sort; }
# Flag SDK calls whose first argument is the key; generic method names count only on a flag-ish receiver.
CALL="(?:\bget(?:Boolean|String|Number|Object)(?:Value|Details)|\b(?:bool|string|int|float|json)Variation(?:Detail)?|\b(?:Bool|String|Int|Float|JSON)Variation(?:Detail)?|\bget_(?:boolean|string|integer|float|object)_value|\bis_enabled|\bisOn|\bgetFeatureValue|\bevalFeature|\bhasFeature|\b\w*(?i:flag|feature|toggle|unleash|launchdarkly|ldclient|ld|openfeature|growthbook|configcat|split)\w*\s*\.\s*(?:variation(?:Detail)?|isEnabled|IsEnabled|getValue(?:Async)?|getTreatment))\s*\(\s*['\"\`]([\w.:/-]+)['\"\`]"
ENVF='\b((?:FEATURE|FF|FLAG|TOGGLE|ENABLE|DISABLE|KILL)_[A-Z0-9_]+|[A-Z][A-Z0-9_]*_(?:ENABLED|DISABLED|FLAG|FEATURE|KILLSWITCH))\b'
PUB='\b((?:NEXT_PUBLIC|VITE|REACT_APP|EXPO_PUBLIC|NUXT_PUBLIC|GATSBY|PUBLIC)_\w*(?:FLAG|FEATURE|ENABLE|DISABLE|TOGGLE|KILL)\w*)\b'
echo '# 0a delivery objects (Rollout, AnalysisTemplate, Flagger Canary/MetricTemplate) and Spinnaker/Kayenta stages — discovered, never a guessed dir'
rg -l --pcre2 -g '*.{yml,yaml,tpl}' "${X[@]}" '^\s*kind:\s*(Rollout|AnalysisTemplate|ClusterAnalysisTemplate|Canary|MetricTemplate)\s*$' . | sort > "$SCAN/delivery.txt"; cat "$SCAN/delivery.txt"
rg -l --pcre2 -g '*.{json,yml,yaml}' "${X[@]}" '\bkayentaCanary\b' . | while IFS= read -r f; do rg -n -H --pcre2 '\bkayentaCanary\b|"?(marginal|pass)"?\s*:\s*"?\d+' "$f"; done
echo '# 0b render (offline, isolated kubeconfig): reuse a render already in $SCAN or infrastructure render.sh; else kubectl kustomize / helm template'
if [ -z "$(RENDERS)" ] && [ -s "$SCAN/delivery.txt" ]; then RS=.claude/skills/k8s-render-scan/scripts/render.sh; : > "$SCAN/none.kubeconfig"
  if [ -f "$RS" ]; then bash "$RS" . --out="$SCAN" --quiet; echo "render.sh exit=$?"; else
    rg --files -g '**/kustomization.{yml,yaml}' "${X[@]}" . | sed 's|/[^/]*$||' | while IFS= read -r d; do
      rg -q --pcre2 '^\s*-\s*(https?://|github\.com/|git@)|\?ref=' "$d" -g 'kustomization.{yml,yaml}' && { echo "blocked (remote base): $d"; continue; }
      KUBECONFIG="$SCAN/none.kubeconfig" kubectl --kubeconfig="$SCAN/none.kubeconfig" kustomize "$d" > "$SCAN/render-$(echo "$d" | tr '/.' '__').yaml" 2>>"$SCAN/render.err" || echo "render FAILED: $d"; done
    rg --files -g '**/Chart.yaml' "${X[@]}" . | sed 's|/[^/]*$||' | while IFS= read -r d; do
      KUBECONFIG="$SCAN/none.kubeconfig" helm template x "$d" > "$SCAN/render-$(echo "$d" | tr '/.' '__').yaml" 2>>"$SCAN/render.err" || echo "render FAILED: $d"; done; fi; fi
RENDERS | sed 's|.*/||'
echo '# 5 canary gate rows: source (cited) and render (applied); render-only rows are overlay or values changes'
printf 'groups:\n- name: canary-analysis\n  rules:\n' > "$SCAN/analysis-rules.yaml"
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$SCAN" && cat > gate.awk <<'AWK'
function ind(t) { match(t, /^ */); return RLENGTH }
function val(t) { sub(/^[^:]*:[ \t]*/, "", t); sub(/[ \t]+#.*$/, "", t); gsub(/^["']|["']$/, "", t); return t }
function rule(nm, ln, e) { if (R == "" || pv != "prometheus" || e == "") return; gsub(/\{\{[^}]*\}\}/, "1m", e); gsub(/\n/, "\n      ", e)
  printf "  - alert: \"%s:%d:%s\"\n    expr: |\n      %s\n", FILENAME, ln, nm, e >> R }
function emit_m(  c, sco) { if (mn == "") return; c = ""
  if (sc ~ /(>=|=>)[ \t]*0(\.0*)?[ \t]*$/ || fc ~ /<[ \t]*0(\.0*)?[ \t]*$/) c = c " NEVER-FAILS"
  if (sc == "" && fc == "" && pv != "job") c = c " NO-CONDITION"
  if (cnt ~ /^[0-9]+$/ && fl ~ /^[0-9]+$/ && fl + 0 >= cnt + 0) c = c " LIMIT>=COUNT"
  if (sc != "" && fc != "" && il == "") c = c " NO-INCONCLUSIVE-LIMIT"
  if ((mn in dry) || dryall) c = c " DRYRUN"
  if (q ~ /or[ \t]+vector\([ \t]*0[ \t]*\)|scalar\(/) c = c " ZERO-FALLBACK"
  sco = (q ~ /rollouts[-_]pod[-_]template[-_]hash/) ? "hash" : (q ~ /\{\{ *args\./) ? "args" : (q == "" ? "-" : "no")
  if (sco == "no") c = c " UNSCOPED"
  printf "%s:%d: %s %s metric=%s provider=%s count=%s failureLimit=%s inconclusiveLimit=%s success=[%s] failure=[%s] scope=%s ->%s\n", FILENAME, ml, k, n, mn, (pv == "" ? "?" : pv), (cnt == "" ? "-" : cnt), (fl == "" ? "0" : fl), (il == "" ? "-" : il), sc, fc, sco, (c == "" ? " ok" : c)
  rule(mn, ml, q); mn = ""; sc = ""; fc = ""; cnt = ""; fl = ""; il = ""; pv = ""; q = "" }
function flush(  c) { emit_m()
  if (k == "Rollout") { c = ""
    if (strat == "canary" && sw > 0 && !an) c = " NO-ANALYSIS"
    if (strat == "blueGreen" && ap != "false" && !pre) c = " BG-AUTO-PROMOTE"
    printf "%s:%d: Rollout %s strategy=%s setWeight=%d analysis=%s autoPromotion=%s prePromotion=%s templates=%s ->%s\n", FILENAME, dl, n, (strat == "" ? "?" : strat), sw, (an ? "yes" : "no"), (ap == "" ? "default" : ap), (pre ? "yes" : "no"), (refs == "" ? "-" : substr(refs, 2)), (c == "" ? " ok" : c) }
  if (k == "Canary" && api ~ /flagger/) { c = ""; if (skip) c = c " SKIP-ANALYSIS"; if (nm <= 0) c = c " NO-METRICS"
    printf "%s:%d: Canary %s metrics=%s threshold=%s interval=%s skipAnalysis=%s ->%s%s\n", FILENAME, dl, n, (nm < 0 ? "absent" : nm), (th == "" ? "-" : th), (iv == "" ? "-" : iv), (skip ? "true" : "false"), (c == "" && fm == "" ? " ok" : c), fm }
  if (k == "MetricTemplate" && api ~ /flagger/) { c = (q ~ /\{\{ *target *\}\}/) ? "target" : "no"
    printf "%s:%d: MetricTemplate %s provider=%s scope=%s ->%s\n", FILENAME, dl, n, pv, c, (c == "no" ? " UNSCOPED" : " ok"); rule(n, dl, q) }
  k = ""; n = ""; api = ""; strat = ""; sw = 0; an = 0; ap = ""; pre = 0; refs = ""; skip = 0; nm = -1; th = ""; iv = ""; fm = ""
  split("", dry); dryall = 0; indry = 0; inm = 0; inq = 0; q = ""; pv = "" }
FNR == 1 { if (NR > 1) flush(); k = ""; nm = -1 }
/^---/ { flush(); next }
/^[ \t]*#/ { next }
{ i = ind($0); s = $0; sub(/^ */, "", s) }
inq { if (s == "" || i > qi) { if (s != "") q = q (q == "" ? "" : "\n") s; next } inq = 0 }
/^apiVersion:/ { api = val($0) }
/^kind:/ { k = val($0); dl = FNR }
/^  name:/ && n == "" { n = val($0) }
k ~ /AnalysisTemplate$/ {
  if (s ~ /^dryRun:/) { indry = 1; di = i; next }
  if (indry && i <= di && s !~ /^- /) indry = 0
  if (indry && s ~ /metricName:/) { v = val(s); if (v ~ /[.*]/) dryall = 1; dry[v] = 1; next }
  if (s ~ /^metrics:/) { emit_m(); inm = 1; mi = i; next }
  if (inm && i <= mi && s !~ /^- /) { emit_m(); inm = 0 }
  if (inm && s ~ /^- / && i <= mi + 2) { emit_m(); mn = "?"; ml = FNR; fi = i + 2; s = substr(s, 3); i = fi }
  if (mn != "" && i == fi) { if (s ~ /^name:/) mn = val(s); else if (s ~ /^successCondition:/) sc = val(s); else if (s ~ /^failureCondition:/) fc = val(s)
    else if (s ~ /^count:/) cnt = val(s); else if (s ~ /^failureLimit:/) fl = val(s); else if (s ~ /^inconclusiveLimit:/) il = val(s) }
  if (mn != "" && i > fi && pv == "" && s ~ /^(prometheus|datadog|newRelic|wavefront|influxdb|cloudWatch|graphite|kayenta|web|job|skywalking|plugin):/) { pv = s; sub(/:.*/, "", pv) }
}
(k ~ /AnalysisTemplate$/ || k == "MetricTemplate") && s ~ /^query:/ { v = val(s); if (v ~ /^[|>][-+]?$/) { inq = 1; qi = i; q = "" } else q = v; next }
k == "MetricTemplate" && s ~ /^type:/ { pv = val(s) }
k == "Rollout" { if (s ~ /^canary:/) strat = "canary"; if (s ~ /^blueGreen:/) strat = "blueGreen"
  if (s ~ /^- setWeight:/) sw++; if (s ~ /^(- )?analysis:/) an = 1; if (s ~ /^prePromotionAnalysis:/) pre = 1
  if (s ~ /^autoPromotionEnabled:/) ap = val(s); if (s ~ /^(- )?templateName:/) { t = s; sub(/^- /, "", t); refs = refs "," val(t) } }
k == "Canary" && api ~ /flagger/ { if (s ~ /^skipAnalysis:[ \t]*true/) skip = 1; if (s ~ /^threshold:/) th = val(s); if (s ~ /^interval:/ && iv == "") iv = val(s)
  if (s ~ /^metrics:/) { nm = 0; fmi = i; next }
  if (nm >= 0 && s ~ /^- / && i <= fmi + 2) { nm++; cm = "?"; ci = i + 2; s = substr(s, 3); i = ci }
  if (nm > 0 && i == ci && s ~ /^name:/) cm = val(s)
  if (nm > 0 && s ~ /^min:/ && val(s) ~ /^0(\.0*)?$/) fm = fm " NEVER-FAILS(" cm ": thresholdRange.min 0)" }
END { flush() }
AWK
) || echo "NOT-RUN: could not write gate.awk into $SCAN: its rows below are missing, not clean"
GATE="$SCAN/gate.awk"
while IFS= read -r f; do [ -n "$f" ] && awk -v R="$SCAN/analysis-rules.yaml" -f "$GATE" "$f"; done < "$SCAN/delivery.txt" | tee "$SCAN/gate-src.txt"
RENDERS | while IFS= read -r f; do awk -v R= -f "$GATE" "$f"; done > "$SCAN/gate-render.txt"
awk 'NR == FNR { k = $0; sub(/^[^ ]+ /, "", k); s[k] = 1; next } { k = $0; sub(/^[^ ]+ /, "", k); if (!(k in s)) print "render-only: " $0 }' "$SCAN/gate-src.txt" "$SCAN/gate-render.txt"
echo '# 5g selector grounding: observability rule-inventory.py --check=selectors (when installed) on every Prometheus query above'
RI=.claude/skills/alert-rule-lint/scripts/rule-inventory.py
if ! rg -q 'alert:' "$SCAN/analysis-rules.yaml"; then echo 'grounding: N/A (no Prometheus query)'
elif [ ! -f "$RI" ]; then echo 'grounding: NOT-RUN (owner pack observability not installed) — every query row stays [report-flagged] selector not grounded'
else if [ -z "${INV:-}" ]; then INV="$SCAN/inventory.txt"; NM='([A-Za-z_:][\w.:]*)'   # alert-rule-lint pre-flight step 2, verbatim; that file wins on a difference
  { rg -U --pcre2 -o --no-filename -r '$1' "(?:new\s+(?:\w+\.)?(?:Counter|Gauge|Histogram|Summary)|make(?:Counter|Gauge|Histogram|Summary)Provider)\s*(?:<[^>]*>)?\(\s*\{[^}]*?\bname\s*:\s*['\"]${NM}['\"]" "${CODE[@]}" "${X[@]}" .
    rg -U --pcre2 -o --no-filename -r '$1' "(?:\bprometheus_client\.|(?<![.\w]))(?:Counter|Gauge|Histogram|Summary|Info|Enum)\(\s*['\"]${NM}['\"]" "${CODE[@]}" "${X[@]}" .
    rg -U --pcre2 -o --no-filename -r '$1' "(?:Counter|Gauge|Histogram|Summary)Opts\s*\{[^}]*?\bName:\s*\"${NM}\"" "${CODE[@]}" "${X[@]}" .
    rg -U --pcre2 -o --no-filename -r '$1' "(?:\b(?:Counter|Timer|Gauge|DistributionSummary|LongTaskTimer)\.builder|\bregistry\.(?:counter|timer|gauge|summary)|\b(?:create|Create)(?:Counter|Histogram|UpDownCounter|Gauge|Observable(?:Gauge|Counter|UpDownCounter))(?:<\w+>)?|\bcreate_(?:counter|histogram|up_down_counter|gauge|observable_\w+)|\b(?:Int64|Float64)(?:Counter|Histogram|UpDownCounter|Gauge|Observable(?:Counter|Gauge|UpDownCounter))|\bMetrics\.Create(?:Counter|Gauge|Histogram|Summary))\(\s*['\"]${NM}['\"]" "${CODE[@]}" "${X[@]}" .
  } | sort -u > "$INV"; fi
  RF=(); while IFS= read -r f; do RF+=("$f"); done < <(rg -l --pcre2 -g '*.{yml,yaml}' "${X[@]}" '^\s*-?\s*record:\s*\S' .)
  echo "inventory: $(wc -l < "$INV" | tr -d ' ') names; recording-rule files: ${#RF[@]}"
  python3 -B "$RI" "$SCAN/analysis-rules.yaml" ${RF[@]+"${RF[@]}"} --check=selectors --inventory="$INV" --format=text --all > "$SCAN/grounding.txt"; echo "rule-inventory exit=$?"
  rg -F "$SCAN/analysis-rules.yaml" "$SCAN/grounding.txt"; fi
echo '# 1 flag registries (keys) and SDK call sites (keys read in code)'
rg --files -g '**/*{flag,flags,feature,features,toggle,toggles}*.{yml,yaml,json}' -g '**/*.flagd.json' "${X[@]}" -g '!**/package*.json' . | sort > "$SCAN/registries.txt"; cat "$SCAN/registries.txt"
while IFS= read -r f; do case "$f" in
  *.json) python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); f=d.get("flags") or d.get("features") or {}; [print(k) for k in (f if isinstance(f,dict) else [x.get("name") for x in f if isinstance(x,dict)])]' "$f" ;;
  *) awk '/^(flags|features|toggles):[ \t]*$/ { on = 1; next } on && /^[^ #]/ { on = 0 } on && /^  [A-Za-z0-9_.:\/-]+:/ { k = $1; sub(/:$/, "", k); gsub(/["\x27]/, "", k); print k }' "$f" ;;
esac | sed "s|^|$f	|"; done < "$SCAN/registries.txt" | sort -u > "$SCAN/keys.tsv"; echo "registry keys: $(wc -l < "$SCAN/keys.tsv" | tr -d ' ')"
rg -n -o --pcre2 "${CODE[@]}" "${X[@]}" -r '$1' "$CALL" . | "${NC[@]}" | sort > "$SCAN/calls.txt"; echo "SDK call sites: $(wc -l < "$SCAN/calls.txt" | tr -d ' ')"
cut -d: -f3- "$SCAN/calls.txt" | sort -u > "$SCAN/called.txt"; cut -f2 "$SCAN/keys.tsv" | sort -u > "$SCAN/declared.txt"
echo "called, never declared (evaluates to its default forever): $(comm -23 "$SCAN/called.txt" "$SCAN/declared.txt" | tr '\n' ' ')"
echo '# 1-2 reference count per declared key (quoted literal, and its SCREAMING_SNAKE form), age from git; harness check on keys with a call site'
while IFS="$(printf '\t')" read -r f key; do
  lit=$(rg -c -F "${CODE[@]}" "${X[@]}" -e "'$key'" -e "\"$key\"" -e "\`$key\`" . | awk -F: '{ s += $NF } END { print s + 0 }')
  up=$(printf '%s' "$key" | tr 'a-z.:/-' 'A-Z____'); snake=$(rg -c -F "${CODE[@]}" "${X[@]}" -e "$up" . | awk -F: '{ s += $NF } END { print s + 0 }')
  age=$(git log --diff-filter=A --format=%as -S"$key" -- "$f" 2>/dev/null | tail -1)
  called=$(rg -q -x -F -e "$key" "$SCAN/called.txt" && echo yes || echo no)
  printf '%s\t%s\tliteral=%s\tsnake=%s\tcall-site=%s\tadded=%s\n' "$f" "$key" "$lit" "$snake" "$called" "${age:-unknown}"
done < "$SCAN/keys.tsv" | tee "$SCAN/refs.tsv" | awk -F'\t' '$3 == "literal=0" || $4 != "snake=0" || $5 == "call-site=no"'
awk -F'\t' '$5 == "call-site=yes" && $3 == "literal=0" { bad++ } $5 == "call-site=yes" { n++ } END { print (bad ? "HARNESS BROKEN: " bad " keys with a call site count 0 — fix the globs before any DEAD row" : "harness ok (" n + 0 " keys with a call site all counted)") }' "$SCAN/refs.tsv"
echo '# 2 flags hard-coded in code; 3 registry keys missing an owner, or an expiry on a release flag'
rg -n --pcre2 "${CODE[@]}" "${X[@]}" '^(?:export\s+)?(?:const|let|var)\s+\w*(?i:flag|feature|enable|toggle)\w*\s*(?::\s*\w+\s*)?=\s*(?:true|false)\s*;?\s*(?://.*)?$|^[A-Z][A-Z0-9_]*(?:FLAG|FEATURE|ENABLE|TOGGLE)[A-Z0-9_]*\s*=\s*(?:True|False)\s*(?:#.*)?$|^\s*(?:(?:public|private|protected)\s+)?static\s+final\s+boolean\s+\w*(?i:flag|feature|enable|toggle)\w*\s*=\s*(?:true|false)\s*;' . | "${NC[@]}"
while IFS= read -r f; do case "$f" in *.json) ;; *) awk -v F="$f" 'function out() { if (k != "" && (!o || !(e || p))) print F ":" kl ": " k " missing=" (o ? "" : "owner ") (e || p ? "" : "expiry") }
  /^(flags|features|toggles):/ { on = 1; next } on && /^[^ #]/ { out(); k = ""; on = 0 } on && /^  [A-Za-z0-9_.:\/-]+:/ { out(); k = $1; sub(/:$/, "", k); kl = FNR; o = 0; e = 0; p = 0; next }
  on && /^    owner:/ { o = 1 } on && /^    (expires|expiry|expiration|remove_by|removal|sunset|until|ticket):/ { e = 1 } on && /^    (type|kind):[ \t]*(permanent|ops|operational|kill-?switch|ramp|experiment)/ { p = 1 } END { out() }' "$f" ;; esac; done < "$SCAN/registries.txt"
echo '# 4 kill-switch candidates: env-var flags read at module scope (boot) vs per call; risky keys'
rg -n --pcre2 "${CODE[@]}" "${X[@]}" "(?:process\.env\.|process\.env\[['\"]|os\.(?:environ\[|environ\.get\(|getenv\()['\"]|os\.Getenv\(\"|ENV\[['\"]|System\.getenv\(\")$ENVF" . | "${NC[@]}" | awk -F: '{ l = $0; sub(/^[^:]+:[0-9]+:/, "", l); print ((l ~ /^(export |const |let |var |[A-Z_][A-Z0-9_]* *=|static |final )/) ? "boot-read" : "per-call") "\t" $0 }'
rg -n --pcre2 "${CODE[@]}" "${X[@]}" -i "$CALL" . | rg -i --pcre2 '\b(pay|refund|charge|checkout|billing|invoice|payout|transfer|delete|purge|wipe|migrat|webhook|email|sms|notify)' | "${NC[@]}"
echo '# 6 per-environment values: env-var flags across .env.*, compose, rendered env; registry environments blocks'
rg -n --hidden --pcre2 -g '**/.env*' -g '*compose*.{yml,yaml}' -g '!**/node_modules/**' "^\s*-?\s*$ENVF\s*[=:]\s*\S" . | sort
RENDERS | while IFS= read -r f; do rg -n -A1 --pcre2 "^\s*-\s*name:\s*$ENVF" "$f"; done
while IFS= read -r f; do case "$f" in *.json) ;; *) awk -v F="$f" '
  function chk(  n, i, v, d, nu) { n = split(ev, a, ","); d = 0; nu = 1; for (i = 1; i <= n; i++) { v = a[i]; sub(/^[^:]*:[ \t]*/, "", v); gsub(/[ \t{}"\x27]/, "", v); if (v !~ /^[0-9.]+$/) nu = 0; if (i > 1 && v != f1) d = 1; if (i == 1) f1 = v }
    if (d) print F ":" el ": " k " " (nu ? "RAMP (precedents § 27)" : (ev ~ /prod[a-z]*:[ \t]*(true|on|1)([ \t,]|$)/ && ev ~ /:[ \t]*(false|off|0)([ \t,]|$)/) ? "PROD-AHEAD" : (ev ~ /prod[a-z]*:[ \t]*(false|off|0)([ \t,]|$)/) ? "STAGED" : "DRIFT") " {" ev "}"; ev = "" }
  /^  [A-Za-z0-9_.:\/-]+:/ { if (ev != "") chk(); k = $1; sub(/:$/, "", k); ine = 0; next }
  /^    (environments|envs):/ { el = FNR; v = $0; sub(/^[^:]*:[ \t]*/, "", v); if (v ~ /^\{/) { gsub(/[{}]/, "", v); ev = v; chk() } else { ine = 1; ev = "" } next }
  ine && /^      [A-Za-z0-9_-]+:/ { t = $0; sub(/^ +/, "", t); ev = ev (ev == "" ? "" : ",") t; next }
  ine { ine = 0; if (ev != "") chk() }
  END { if (ev != "") chk() }' "$f" ;; esac; done < "$SCAN/registries.txt"
echo '# 7 a flag that selects config, credentials or routing (call site with a config read within 2 lines)'
rg -n -U --pcre2 "${CODE[@]}" "${X[@]}" "${CALL}[^\n]*\n?(?:[^\n]*\n){0,2}?[^\n]*(?:process\.env|os\.environ|os\.Getenv|config\.get|ConfigService)[^\n]*(?i:host|url|dsn|endpoint|region|bucket|queue|secret|database|db_|key)" . | rg --pcre2 "$CALL" | "${NC[@]}"
echo '# 8 SDK calls whose default (the value on provider outage, a missing key, an uninitialised client) is true'
rg -n --pcre2 "${CODE[@]}" "${X[@]}" "${CALL}[^\n]*,\s*(?:\(\s*\)\s*=>\s*|lambda[^:\n]*:\s*|default(?:_value)?\s*=\s*|fallback(?:_function)?\s*=\s*(?:lambda[^:\n]*:\s*)?)?(?:true|True)\b(?:\s*\)|\s*,)" . | "${NC[@]}"
echo '# 9 build-time flags: public env inlined by the bundler; flag build args'
rg -n --pcre2 "${CODE[@]}" "${X[@]}" "(?:process\.env|import\.meta\.env)\.$PUB" . | "${NC[@]}"
rg -n --hidden --pcre2 -g 'Dockerfile*' -g '*.dockerfile' -g 'Containerfile*' -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '!**/node_modules/**' "^\s*ARG\s+$ENVF|--build-arg[ =]+$ENVF|^\s*ARG\s+$PUB|--build-arg[ =]+$PUB" .
exit 0   # the last search finding nothing is a normal end, not a failure
