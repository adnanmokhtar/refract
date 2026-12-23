#!/usr/bin/env bash
# k8s-api-version-scan.sh [root]: removed APIs, schemas, admission and support windows over the render
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:?render first: k8s-render-scan § 0}"; AV="${AV:-$SK/k8s-api-version-scan/scripts/apiversion.sh}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/.git/**' -g '!**/{test,tests,testdata,__tests__,fixtures}/**' -g '!**/*.{spec,test}.*'
   -g '!**/{docs,locales,i18n,translations}/**')

# Gate 3. The target minor(s): print every source, pick the oldest and newest the deployed clusters run.
rg -n --pcre2 'kindest/node:v1\.\d+|^\s*kubeVersion:\s|--kube-version[ =]|\b(cluster_version|kubernetes_version|min_master_version)\s*=|\bdoctl\s+kubernetes\s+cluster\s+create\b|--(cluster-)?version[ =]v?1\.\d{2}\b' \
   "${X[@]}" -g '!*.lock' .
# 1. Helm guards that render a removed API only on old clusters (precedent 12), and CI that forces API versions.
echo '# 1 Helm guards that render a removed API only on old clusters (precedent 12), and CI that forces API versions.'
rg -n --pcre2 '\.Capabilities\.(APIVersions\.Has|KubeVersion)|\bsemverCompare\b' -g '**/templates/**' "${X[@]}" .
rg -n --pcre2 '\s--api-versions[ =]' "${X[@]}" .
# 3. Namespace Pod Security labels set outside the render (a runbook `kubectl label ns`), and Gatekeeper templates (gator lane).
echo '# 3 Namespace Pod Security labels set outside the render (a runbook `kubectl label ns`), and Gatekeeper templates '
rg -n --pcre2 'pod-security\.kubernetes\.io/(enforce|warn|audit)(-version)?\b' "${X[@]}" .
rg -l --pcre2 '^kind:\s*(ConstraintTemplate|K8s[A-Z]\w+)\s*$' "${X[@]}" .
# 4. The tool the repo itself uses for removals (kubent bare reads the ambient context: precedent 55).
echo '# 4 The tool the repo itself uses for removals (kubent bare reads the ambient context: precedent 55).'
rg -n --pcre2 '\bkubent\b' "${X[@]}" .

# The four §§. When a Capabilities guard exists (group 1), render at the oldest minor first, then run this.
# TARGET=<oldest>[,<newest>] comes from the first group. FETCH=1 allows one credential-free HTTPS fetch per kind into $SCAN/schemas.
bash "$SK/k8s-render-scan/scripts/render-json.sh" "$SCAN"
[ -n "${TARGET:-}" ] || { echo "NOT-RUN: joins of §1 to §4: set TARGET=<oldest>,<newest> from the first group and run again"; exit 0; }
(cd "$SCAN" && bash "$AV" "$SCAN" --target="$TARGET" ${FETCH:+--fetch-schemas}) > "$SCAN/api.tsv"
column -t -s "$(printf '\t')" "$SCAN/apiversion-ledger.tsv"; awk -F'\t' '{ print $1 "\t" $2 }' "$SCAN/api.tsv" | sort | uniq -c; cat "$SCAN/api.tsv"
