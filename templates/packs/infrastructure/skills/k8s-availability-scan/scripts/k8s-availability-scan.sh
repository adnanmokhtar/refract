#!/usr/bin/env bash
# k8s-availability-scan.sh [root]: probes, disruption budgets, autoscaling, spread, rollout and shutdown over the render
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/k8s.XXXXXX")}"
RS="$SK/k8s-render-scan/scripts"   # render.sh ships with k8s-render-scan
[ -f "$SCAN/render-ledger.tsv" ] || bash "$RS"/render.sh . --out="$SCAN" ${KUBE_VERSION:+--kube-version="$KUBE_VERSION"}
bash "$SK/k8s-render-scan/scripts/render-json.sh" "$SCAN"
ROOT="$PWD"; (cd "$SCAN" && bash "$SK/k8s-availability-scan/scripts/availability.sh" "$SCAN" --repo="$ROOT") > "$SCAN/availability.tsv"   # §1–§9 candidate rows
awk -F'\t' 'NR > 1 { print $1, $2 }' "$SCAN/availability.tsv" | sort | uniq -c; cat "$SCAN/availability.tsv"                                # counts per § and class

X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/.git/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.terraform/**'
   -g '!**/{test,tests,testdata,__tests__,spec,e2e,fixtures,__mocks__,mocks,examples}/**' -g '!**/*.{spec,test,e2e-spec}.*'
   -g '!**/*_test.go' -g '!**/{jest,vitest}.setup.*' -g '!**/setupTests.*' -g '!*.{lock,snap,map,svg}' -g '!**/{locales,i18n,translations}/**')
CODE=(-g '!*.{md,mdx,yml,yaml,json,txt}')                       # app code only: the drain and the lock live there
RB=(-g '*.{md,sh,bash,mk,tf,yml,yaml}' -g 'Makefile' -g 'Justfile')   # runbooks and IaC ARE read here: the cluster shape lives there

# 5. Leader election or a lock in code (precedent 5: a 1-replica Recreate singleton is intended).
echo '# 5 Leader election or a lock in code (precedent 5: a 1-replica Recreate singleton is intended).'
rg -n --pcre2 '(?i)\bleader[-_]?elect\w*|\bleaderelection\b|\bLeaseLock\b|\bpg_try_advisory_lock\b|\bredlock\b|\bShedLock\b|@SchedulerLock\b' "${X[@]}" "${CODE[@]}" .
# 7. The app's drain: a shutdown constant, a server-close timer, a framework grace setting (precedent 46). Comment lines dropped.
echo '# 7 The apps drain: a shutdown constant, a server-close timer, a framework grace setting (precedent 46). Comment '
rg -n --pcre2 '(?i)\b(?:shutdown|drain|grace(?:ful)?|terminat\w*)_?(?:drain_)?(?:timeout|delay|period|seconds|ms)\w*\s*[:=]\s*[\d_.]+|\bforceCloseConnections\b|\bcloseGraceDelay\b|\benableShutdownHooks\s*\(|\bserver\.close\s*\(|timeout-per-shutdown-phase|\bgraceful[-_]timeout\b|\bGracefulStop\s*\(|\.Shutdown\s*\(\s*ctx|\bshutdown_timeout\b' "${X[@]}" "${CODE[@]}" . \
  | rg -v --pcre2 '^[^:]+:\d+:\s*(?:\*|//|#|/\*)'
# 8. Cluster shape: node pools, node counts (precedent 8; required anti-affinity needs the nodes).
echo '# 8 Cluster shape: node pools, node counts (precedent 8; required anti-affinity needs the nodes).'
rg -n --pcre2 '(?:\bclusters?\s+create\b|\bcreate\s+cluster\b|\baks\s+create\b)|--node-pool\b[^\n]*\bcount=\d|\b(?:min|max)-nodes[= ]\d|^\s*(?:node_count|min_node_count|max_node_count|min_nodes|max_nodes|desired_size|min_size|initial_node_count)\s*=' "${RB[@]}" "${X[@]}" .
# 9. Request-path charts deployed by an Argo Application or Flux HelmRelease (the runbook lines are in inventory-platform.tsv).
echo '# 9 Request-path charts deployed by an Argo Application or Flux HelmRelease (the runbook lines are in inventory-pl'
rg -n --pcre2 '^\s*(?:chart|repoURL):\s*\S*(?:ingress-nginx|nginx-ingress|traefik|contour|envoy-gateway|gateway-helm|kong|haproxy|istio|cert-manager|keda|metrics-server|prometheus-adapter|coredns)\b' -g '*.{yml,yaml}' "${X[@]}" .
