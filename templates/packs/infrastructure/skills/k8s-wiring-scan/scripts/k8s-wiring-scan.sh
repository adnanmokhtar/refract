#!/usr/bin/env bash
# k8s-wiring-scan.sh [root]: names, ports, selectors, policies and volumes that do not join, over the render
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:?render first: k8s-render-scan § 0}"; WS="${WS:-$SK/k8s-wiring-scan/scripts/wiring.sh}"
bash "$SK/k8s-render-scan/scripts/render-json.sh" "$SCAN"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/.git/**' -g '!**/{test,tests,testdata,__tests__,fixtures}/**' -g '!**/*.{spec,test}.*'
   -g '!**/{docs,locales,i18n,translations}/**')

# 0. The render this run reads: envs, objects, failed roots (a failed env reads `blocked (render failed: <env>)` in every §).
echo '# 0 The render this run reads: envs, objects, failed roots (a failed env reads `blocked (render failed: <env>)` in'
awk -F'\t' 'NR > 1 { print; if ($4 != 0) bad++ } END { print (bad + 0) " env(s) did not render" }' "$SCAN/render-ledger.tsv"
# The joins (§ 1–§ 6). One TSV row per candidate: § · CLASS · env · origin · Kind/ns/name · detail · source file:line.
# --repo adds `kubectl create namespace X` runbook lines to the namespaces that exist (§ 4).
ROOT="$PWD"; (cd "$SCAN" && bash "$WS" "$SCAN" --repo="$ROOT" > "$SCAN/wiring.tsv")   # from SCAN: bash 3.2 needs a writable folder
 awk -F'\t' '{ print $1 "\t" $2 }' "$SCAN/wiring.tsv" | sort | uniq -c; cat "$SCAN/wiring.tsv"

# 1. The controls that clear K-CONFIG-ROLL cluster-wide (precedent 13): Reloader / wave installed, by chart or manifest.
echo '# 1 The controls that clear K-CONFIG-ROLL cluster-wide (precedent 13): Reloader / wave installed, by chart or mani'
rg -n --pcre2 'stakater/reloader|reloader\.stakater\.com|wave\.pusher\.com|\bwave-k8s\b' "${X[@]}" .
awk -F'\t' 'NR > 1 && $5 ~ /reloader|wave|external-secrets/' "$SCAN/inventory-platform.tsv"
# 1. The manual control: a runbook that restarts after a config or secret change (a documented partial control, precedent 43).
echo '# 1 The manual control: a runbook that restarts after a config or secret change (a documented partial control, pre'
rg -n --pcre2 '\bkubectl\b[^\n]*\brollout\s+restart\b' -g '*.{md,sh,bash,mk,yml,yaml}' -g 'Makefile' "${X[@]}" .

# 3. DNS paths the join cannot see: NodeLocal DNSCache (needs an ipBlock 169.254.20.10 allow), CNI policy kinds.
echo '# 3 DNS paths the join cannot see: NodeLocal DNSCache (needs an ipBlock 169.254.20.10 allow), CNI policy kinds.'
rg -n --pcre2 '169\.254\.20\.10|\bnode-local-dns\b|\bnodelocaldns\b|^kind:\s*(CiliumNetworkPolicy|CiliumClusterwideNetworkPolicy|GlobalNetworkPolicy)\b' "${X[@]}" .

# 6d. Code or images that call the Kubernetes API: decides every read:AUTOMOUNT-OFF row (a hit + automount off = a finding).
echo '# 6d Code or images that call the Kubernetes API: decides every read:AUTOMOUNT-OFF row (a hit + automount off = a f'
rg -l --pcre2 '@kubernetes/client-node|k8s\.io/client-go|^\s*(from|import)\s+kubernetes\b|io\.kubernetes:client-java|io\.fabric8|\bKubeConfig\b|kube::Client' \
   "${X[@]}" -g '!*.{md,mdx,lock,snap,yml,yaml,json}' .
