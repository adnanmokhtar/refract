#!/usr/bin/env bash
# config-tools.sh: each tool's own validator over COPIES of the config, never in the project tree and never against a cluster.
# Usage: bash config-tools.sh <copies folder printed by telemetry-config-scan.sh> [folder with the binaries]   from the same root
# PROM_YML=<the prometheus.yml the deploy mounts> adds promtool. Render a Helm chart first (helm template, empty kubeconfig).
# A pass proves the file loads, nothing more: no validator reports processor order, unused parts or retention that never deletes.
# Exit: 0 every tool with a file to read ran, 1 a tool is absent (named; that lane did not run), 3 no copies folder.
T="$1"; B="${2:-}"; HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; miss=0
[ -n "$T" ] && [ -f "$T/files.txt" ] || { echo "NOT-RUN: run telemetry-config-scan.sh first and pass the folder it prints"; exit 3; }
tool() { if [ -n "$B" ] && [ -x "$B/$1" ]; then echo "$B/$1"; else command -v "$1"; fi; }
each() { sed -n "s/^$1 //p" "$T/files.txt"; }
need() { [ -n "$(each "$1")" ] || { echo "$2: no file of this kind"; return 1; }; P="$(tool "$2")" || { echo "NOT-RUN: $2"; miss=1; return 1; }; }
mkdir -p "$T/tree"; cut -d' ' -f2- "$T/files.txt" | while IFS= read -r f; do mkdir -p "$T/tree/$(dirname "$f")"; cp "$f" "$T/tree/$f"; done
if need collector otelcol-contrib; then each collector | while IFS= read -r f; do
  "$P" validate --config="file:$T/tree/$f" >/dev/null 2>"$T/v.err" </dev/null; echo "otelcol $f exit $? $(tail -1 "$T/v.err")"; done; fi
if need alloy alloy; then each alloy | while IFS= read -r f; do
  case "$f" in *.y*ml) awk -v K=content -f "$HERE/blk.awk" "$f" > "$T/tree/$f.alloy"; f="$f.alloy";; esac
  "$P" validate "$T/tree/$f" </dev/null; echo "alloy $f exit $?"; done; fi
if need loki loki; then each loki | while IFS= read -r f; do
  echo "loki $f: $("$P" -config.file="$T/tree/$f" -verify-config -config.expand-env=true 2>&1 </dev/null | tail -1)"; done; fi
if need dashboard dashboard-linter; then printf 'exclusions:\n' > "$T/dl.lint"
  for r in template-job-rule template-instance-rule target-job-rule target-instance-rule template-label-promql-rule \
    template-on-time-change-reload-rule panel-title-description-rule uneditable-dashboard; do
    printf '  %s: { reason: "style or multi-datasource noise" }\n' "$r" >> "$T/dl.lint"; done
  each dashboard | while IFS= read -r f; do echo "$f errors: $("$P" lint -c "$T/dl.lint" "$T/tree/$f" 2>&1 </dev/null | rg -c '❌' - || echo 0)"; done; fi
if [ -n "$PROM_YML" ]; then if P="$(tool promtool)"; then cp "$PROM_YML" "$T/tree/prometheus-under-test.yml"
  "$P" check config "$T/tree/prometheus-under-test.yml"; echo "promtool exit $?"; else echo "NOT-RUN: promtool"; miss=1; fi
else echo "promtool: pass PROM_YML=<file> to check the scrape config"; fi
exit $miss
