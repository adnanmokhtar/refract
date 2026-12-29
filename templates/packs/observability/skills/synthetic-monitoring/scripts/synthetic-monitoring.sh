#!/usr/bin/env bash
# synthetic-monitoring.sh: user journeys no probe drives, and probes that cannot page (candidates by class)
# Usage: bash synthetic-monitoring.sh [root]; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such root: $1"; exit 3; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/synthetic-monitoring.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
T="$O"; RI="$HERE/../../alert-rule-lint/scripts/rule-inventory.py"
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,target,vendor,.venv,venv,coverage,.next,.nuxt,.output,.terraform,.git}/**' -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock}' -g '!**/*.min.*')
CODE=(-g '*.{ts,tsx,js,jsx,mjs,cjs,py,go,java,kt,cs,rb,php}' -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,synthetics,__checks__,k6,load}/**' -g '!**/*.{spec,test,e2e,check}.*' -g '!**/*_test.go' -g '!**/test_*.py')
J='(?:log-?in|sign-?in|sign-?up|register|auth|session|checkout|cart|basket|pay|payment|billing|order|subscri|password|reset|otp|verify)'
# 0 probe-config inventory, one lane per line: k6 · Checkly · blackbox / Probe CRD · vendor and cloud resources · scheduled runners.
g '0 probe configs, by tool'
{ rg -l --pcre2 "from\s+['\"]k6(?:/[\w/-]+)?['\"]" -g '*.{js,mjs,cjs,ts}' "${X[@]}" . | sed 's/^/k6 /'
  rg -l --pcre2 "from\s+['\"]checkly(?:/constructs)?['\"]|\bnew\s+(?:ApiCheck|BrowserCheck|MultiStepCheck|UrlMonitor|TcpMonitor|CheckGroup(?:V2)?)\s*\(" -g '*.{ts,js,mjs,cjs}' "${X[@]}" . | sed 's/^/checkly /'
  rg -l --pcre2 '^\s*metrics_path:\s*["\x27]?/probe\b|^kind:\s*Probe\s*$|^\s*prober:\s*(?:http|tcp|icmp|dns|grpc)\b' -g '*.{yml,yaml,json,jsonnet,libsonnet}' "${X[@]}" . | sed 's/^/blackbox /'
  rg -l --pcre2 'resource\s+"(?:datadog_synthetics_test|aws_synthetics_canary|google_monitoring_uptime_check_config|azurerm_application_insights_(?:standard_)?web_test|newrelic_synthetics_\w+|grafana_synthetic_monitoring_check|checkly_check|uptimerobot_monitor|pingdom_check|betteruptime_monitor)"|AWS::Synthetics::Canary|\bnew\s+(?:synthetics\.)?Canary\s*\(' -g '*.{tf,json,yml,yaml,ts,js,py}' "${X[@]}" . | sed 's/^/vendor /'
  rg -l --hidden --pcre2 '^\s*-?\s*cron:|^\s*schedule:\s*$' -g '.github/workflows/*.{yml,yaml}' -g '.gitlab-ci.yml' -g '.circleci/config.yml' . | while IFS= read -r f; do rg -q --pcre2 '\bplaywright\s+test\b|\bk6\s+(?:run|cloud)\b|\bcheckly\s+(?:test|trigger)\b' "$f" && echo "scheduled $f"; done
} | tee "$T/lanes.txt"; PROBE_PATHS=(); while read -r _ f; do PROBE_PATHS+=("$f"); done < "$T/lanes.txt"
# 1 the journey list: critical-keyword route declarations (API) and file-based pages (web). A journey is a read, never a grep row.
g '1 journeys: routes'
rg -n -i --pcre2 "@(?:Get|Post|Put|Patch|Delete|All|Controller)\(\s*['\"][^'\"]*${J}|\b(?:app|router|server|fastify|instance|r|g|e|mux|routes)\.(?i:get|post|put|patch|delete|all|route)\(\s*['\"][^'\"]*${J}|@(?:app|router|bp|api)\.(?:get|post|put|patch|delete|route)\(\s*['\"][^'\"]*${J}|@(?:Get|Post|Put|Patch|Delete|Request)Mapping\(\s*(?:value\s*=\s*)?['\"][^'\"]*${J}|\bHandle(?:Func)?\(\s*\"[^\"]*${J}" "${CODE[@]}" "${X[@]}" . | tee "$T/routes.txt"
g '1 journeys: pages'
rg --files -g '**/{app,pages,routes,views}/**/*.{tsx,jsx,ts,js,vue,svelte}' "${X[@]}" . | rg -i --pcre2 "/[^/]*${J}[^/]*/(?:page|index|\+page)\.\w+$|/(?:pages|routes|views|screens|app)/[^/]*${J}[^/]*\.(?:tsx|jsx|vue|svelte)$" | sed 's/^/page /' | tee -a "$T/routes.txt"; echo "journey candidates: $(wc -l < "$T/routes.txt" | tr -d ' ')"
g '0 no probe config at all'
if [ ${#PROBE_PATHS[@]} -eq 0 ]; then echo "no probe config in this repository: 2 to 5 are N/A, every journey is a candidate for 1 until the vendor inventory is read"; else
# 2 what each probe targets; 2b targets that are a health, status or bare-domain URL.
g '1 what each probe targets: a journey absent here is a candidate'
rg -n -o --pcre2 "https?://[^\s'\"\`)>,\]]+|\b(?:path|url|target)\s*[:=]\s*['\"][^'\"]+['\"]|page\.goto\(\s*['\"\`][^'\"\`]+" "${PROBE_PATHS[@]}" | tee "$T/targets.txt"
g '2 targets that are only a health, status or bare-domain address'
rg -n --pcre2 "(?:/(?:health|healthz|livez|readyz|ready|alive|ping|status|_health|actuator/health)\b[^/\s]*|https?://[^/\s'\"]+/?['\"]?|\bpath\s*=\s*\"/\")\s*['\"\]]?\s*$" "$T/targets.txt"
# 3 locations per probe (absent = the tool's default: read it).
g '3 locations (absent means the tool'\''s default)'
rg -n --pcre2 '\blocations?\s*[:=]|\bprobes\s*=|\bselected_regions\b|\bgeo_locations?\b|\blocations_(?:public|private)\b|\bprivateLocations\s*:|^\s*region\s*=|\bdistribution\s*:' "${PROBE_PATHS[@]}"
# 4 probe-SLO: SLO specs, vendor SLO resources and registry rows that read a probe series.
g '4 SLOs that read a probe series'
rg -n --pcre2 '\bprobe_(?:success|duration_seconds|http_status_code)\b|resource\s+"(?:datadog_service_level_objective|grafana_slo|newrelic_service_level|google_monitoring_slo)"' -g '*.{yml,yaml,tf,jsonnet,libsonnet}' "${X[@]}" . ; [ -f ai/runtime/slos.md ] && rg -n -i 'probe|synthetic|journey' ai/runtime/slos.md
# 5 the alert path: probes disabled, muted or paused; where each probe notifies; rules on a probe series (gated when they also read a white-box metric).
g '5 probes disabled, muted or paused'
rg -n --pcre2 '\bactivated\s*:\s*false\b|\bmuted\s*:\s*true\b|\bstatus\s*=\s*"paused"|\bstart_canary\s*=\s*false\b|\benabled\s*[:=]\s*false\b|\bis_paused\s*=\s*true\b' "${PROBE_PATHS[@]}"
g '5 where each probe notifies'
rg -n --pcre2 '\balertChannels\s*:|\bnew\s+\w+AlertChannel\s*\(|\bmessage\s*=\s*"[^"]*@[\w-]+|\balert_policy\b|\bnotification_channels\b' "${PROBE_PATHS[@]}"
RULE_DIRS=(); while IFS= read -r d; do RULE_DIRS+=("$d"); done < <(rg -l --pcre2 'probe_success' -g '*.{yml,yaml}' "${X[@]}" . | xargs -n1 dirname 2>/dev/null | sort -u)
g '5 alert rules on a probe series (also reads = gated on a white-box metric)'
[ ${#RULE_DIRS[@]} -gt 0 ] && { if [ -f "$RI" ]; then python3 "$RI" "${RULE_DIRS[@]}" --format=json > "$T/rules.ndjson" 2> "$T/ri.err"; echo "rule-inventory exit $?"; grep -v '^rule-inventory: [0-9]* alerts, ' "$T/ri.err" >&2; python3 -c 'import json, sys
for l in open(sys.argv[1]):
    r = json.loads(l); m = r.get("metrics") or []
    if r.get("kind") != "alert" or not any(x.startswith("probe_") for x in m): continue
    gate = [x for x in m if not x.startswith("probe_")]
    print("%s:%s %s [%s] %s%s" % (r["file"], r["line"], r["name"], r.get("severity") or "-", " ".join(r["expr"].split()), "  <- also reads " + ",".join(gate) if gate else ""))' "$T/rules.ndjson"; else echo "rule-inventory.py not found beside this skill; read the probe alerts by hand" >&2; fi; }
fi
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
