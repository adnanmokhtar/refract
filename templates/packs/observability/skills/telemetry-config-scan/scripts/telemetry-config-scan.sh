#!/usr/bin/env bash
# telemetry-config-scan.sh: collector, shipper, Loki, scrape and dashboard config that loses or hides signals (candidates by class)
# Usage: bash telemetry-config-scan.sh [root]; default root "."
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
O="$(mktemp -d "${TMPDIR:-/tmp}/telemetry-config-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
T="$O"
CFG=(-g '*.{yml,yaml,json,alloy,river,conf,toml}' -g '!**/node_modules/**' -g '!**/{vendor,.git,.terraform,charts/*/charts,dist,build,coverage}/**'
     -g '!**/{test,tests,__tests__,spec,fixtures,__fixtures__,testdata,e2e,mocks}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/{package,package-lock,composer,tsconfig}*.json' -g '!**/*.lock')
ID='(?:trace_?id|traceId|span_?id|spanId|request_?id|requestId|req_?id|reqId|user_?id|userId|session_?id|sessionId|tenant_?id|tenantId|order_?id|orderId|customer_?id|email|client_?ip|remote_?addr|ip|path|url|uri)'
# 0 versions (gate 3): image tags, chart installs (runbooks included: a helm line with no --version pins nothing), chart deps.
g '0 versions: image tags'
rg -n --pcre2 '(?:opentelemetry-collector(?:-contrib|-k8s)?|grafana/(?:loki|promtail|alloy|agent|grafana|tempo)|prom/prometheus|prometheus/prometheus|fluent/fluent-bit|timberio/vector)\S*:v?\d[\w.-]*' -g 'Dockerfile*' "${CFG[@]}" .
g '0 versions: chart installs (no --version pins nothing)'
rg -n --pcre2 '\bhelm\s+(?:upgrade|install|template)\b.*\b(?:loki|promtail|alloy|tempo|opentelemetry-collector|kube-prometheus-stack|fluent-bit|vector)\b' -g '*.{sh,bash,mk,md,yml,yaml}' -g 'Makefile' -g '!**/node_modules/**' .
g '0 versions: chart dependencies'
rg -n -A1 --pcre2 '^\s*-?\s*name:\s*(?:loki|promtail|alloy|tempo|opentelemetry-collector|kube-prometheus-stack|fluent-bit|vector)\s*$' -g 'Chart.yaml' -g 'helmfile*.y*ml' -g '!**/node_modules/**' .
# 1 collector configs (§1–§3, §7): service pipelines + exporters in one file; key diff and processor order per file.
COL=(); while IFS= read -r f; do rg -q --pcre2 '^\s*exporters:\s*$' "$f" && COL+=("$f"); done < <(rg -l --pcre2 '^\s*pipelines:\s*$' "${CFG[@]}" .)
g '1 collector: memory_limiter not first, or a component defined and used by no pipeline'
for f in "${COL[@]}"; do awk -v F="$f" -f "$HERE/keydiff.awk" "$f" "$f"; done
# 2 retry or queue switched off; queues (read for storage); fail-open shippers with no cap.
g '2 exporter retry or queue switched off (a bare sending_queue line is context)'
[ ${#COL[@]} -gt 0 ] && rg -n -H -U --pcre2 '^[ \t]*(?:retry_on_failure|sending_queue):[ \t]*(?:\{\s*enabled:\s*false|\n\s+enabled:\s*false)|^[ \t]*sending_queue:[ \t]*$' "${COL[@]}"
g '2 shipper retry and storage caps'
rg -n -i --pcre2 '^\s*(?:retry_limit\s*[:=]?\s*(?:no_limits|false|-1)\b|storage\.total_limit_size|mem_buf_limit)' -g '*.{conf,yaml,yml}' -g '!**/node_modules/**' .
# 3 tail sampling: the sampler, decision_wait, always_sample, and the trace-id load balancer in front.
g '3 tail sampling: sampler, wait, always_sample, balancer'
[ ${#COL[@]} -gt 0 ] && rg -n -H --pcre2 '^\s*(?:tail_sampling(?:/\S+)?:|decision_wait:|type:\s*always_sample\b|load_?balancing(?:/\S+)?:|routing_key:)' "${COL[@]}"
g '3 tail sampling in Alloy'
rg -n --pcre2 '\botelcol\.(?:processor\.tail_sampling|exporter\.loadbalancing)\s+"' -g '*.{alloy,river,yaml,yml}' -g '!**/node_modules/**' .
# 4 Loki stream labels holding ids: Promtail/Vector label maps, Alloy stage.labels, Fluent Bit Labels.
g '4 Loki stream labels that hold an id (Promtail, Vector)'
rg -n -U --pcre2 "^[ \t]*-?[ \t]*labels:[ \t]*\n(?:[ \t]+[\w.-]+:.*\n)*?[ \t]+${ID}:" "${CFG[@]}" .
g '4 Loki stream labels that hold an id (Alloy)'
rg -n -U --pcre2 "\bstage\.labels\s*\{[^}]*?\bvalues\s*=\s*\{[^}]*?\b${ID}\s*=" -g '*.{alloy,river,yaml,yml}' -g '!**/node_modules/**' .
g '4 Loki stream labels that hold an id (Fluent Bit)'
rg -n -i --pcre2 "^\s*(?:labels|label_keys)\s*[:=]?\s+.*\b${ID}\b" -g '*.conf' -g '*fluent*.y*ml' -g '!**/node_modules/**' .
# 5 shippers: Promtail (EOL) configs and images; Alloy sources, incl. Helm-embedded River.
g '5 Promtail configs (end of life)'
rg -l --pcre2 '^\s*positions:\s*$|^\s*pipeline_stages:\s*$' "${CFG[@]}" .
g '5 Promtail images and charts (end of life)'
rg -n --pcre2 '^\s*(?:image|repository|chart|-?\s*name):\s*\S*\bpromtail\b' -g '*.{yml,yaml,tf,toml}' -g 'Dockerfile*' -g 'Chart.yaml' -g '!**/node_modules/**' .
ALY=(); while IFS= read -r f; do ALY+=("$f"); done < <(rg --files -g '*.{alloy,river}' -g '!**/node_modules/**' . ; rg -l --pcre2 '^\s+(?:loki|otelcol|prometheus|discovery)\.[\w.]+\s+"[\w-]+"\s*\{' -g '*.{yml,yaml}' -g '!**/node_modules/**' .)
g '5 Alloy sources: validate them'
[ ${#ALY[@]} -gt 0 ] && printf '  %s\n' "${ALY[@]}"
# 6 Loki retention: retention_period vs compactor retention_enabled + delete_request_store; unexpanded env.
LOK=(); while IFS= read -r f; do LOK+=("$f"); done < <(rg -l --pcre2 '^\s*(?:limits_config|compactor):\s*$' "${CFG[@]}" .)
g '6 Loki retention keys: a period needs compactor retention_enabled and delete_request_store'
[ ${#LOK[@]} -gt 0 ] && rg -n -H --pcre2 '^\s*(?:retention_period|retention_enabled|delete_request_store|retention_stream):|\$\{\w+' "${LOK[@]}"
# 7 debug exporter; monitor metadata labels vs the Prometheus selectors; telemetry DaemonSets (RBAC routed).
g '7 debug exporter at detailed verbosity'
[ ${#COL[@]} -gt 0 ] && rg -n -H -U --pcre2 '^[ \t]*(?:debug|logging)(?:/\S+)?:\s*\n\s+(?:verbosity:\s*detailed|loglevel:\s*debug)' "${COL[@]}"
g '7 monitors and their labels'
rg -n -A8 --pcre2 '^kind:\s*(?:ServiceMonitor|PodMonitor|Probe|ScrapeConfig)\s*$' -g '*.{yml,yaml}' -g '!**/node_modules/**' . | rg --pcre2 'kind:|-\s{2}(?:name|namespace):|-\s{2}labels:\s*\{|-\s{4}[\w./-]+:\s*\S'
g '7 selectors: does one match each monitor above?'
rg -n -A2 --pcre2 '^\s*(?:serviceMonitorSelector|podMonitorSelector|probeSelector|scrapeConfigSelector|\w+NamespaceSelector|\w+SelectorNilUsesHelmValues):' -g '*.{yml,yaml}' -g '!**/node_modules/**' .
g '7 telemetry agents on every node (their RBAC is routed)'
while IFS= read -r f; do rg -q --pcre2 'otelcol|alloy|promtail|fluent-bit|vector|grafana-agent' "$f" && echo "telemetry DaemonSet: $f"; done < <(rg -l --pcre2 '^kind:\s*DaemonSet\s*$|^\s*type:\s*daemonset\s*$' -g '*.{yml,yaml}' -g '!**/node_modules/**' .)
# 8 dashboards (i18n catalogs also carry a "panels" key): per-target flags for the no-tool lane.
DSH=(); while IFS= read -r f; do rg -q --pcre2 '"(?:targets|schemaVersion)"\s*:' "$f" && DSH+=("$f"); done < <(rg -l --pcre2 '"panels"\s*:' -g '*.json' -g '!**/node_modules/**' -g '!**/{dist,build,coverage,locales,locale,i18n,translations,messages,lang}/**' .)
g '8 dashboards: fixed datasource, no unit, literal window, counter with no rate'
[ ${#DSH[@]} -gt 0 ] && python3 -I "$HERE/dash.py" "${DSH[@]}"
{ printf 'collector %s\n' ${COL[@]+"${COL[@]}"}; printf 'alloy %s\n' ${ALY[@]+"${ALY[@]}"}; printf 'loki %s\n' ${LOK[@]+"${LOK[@]}"}; printf 'dashboard %s\n' ${DSH[@]+"${DSH[@]}"}; } | grep ' .' > "$O/files.txt"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
echo "copies for the tools: $O"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
