#!/usr/bin/env bash
# gitops-audit.sh [root] : GitOps targets and the commands that write past them
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# A tool or lane that did not run prints NOT-RUN or blocked with the reason: that is never a clean result.
# Reads only; working files go to $SCAN (or a new folder under $TMPDIR). bash 3.2 and later.
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

X=(--hidden -g '!.git/**' -g '!**/node_modules/**' -g '!**/{dist,build,out,target,vendor,.venv,venv,__pycache__,coverage,.next,.turbo,generated}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock,svg,map}')
CI=(--hidden -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '.gitlab/**/*.{yml,yaml}' -g '.circleci/*.{yml,yaml}' -g '**/bitbucket-pipelines.yml'
    -g '**/azure-pipelines*.yml' -g '**/Jenkinsfile*' -g '!**/{node_modules,vendor,test,tests,fixtures,__fixtures__,testdata}/**')
SH=(-g '*.{sh,bash}' -g '**/Makefile' -g '**/Justfile' -g '**/Taskfile.{yml,yaml}' -g '!**/{node_modules,vendor,test,tests,fixtures,__fixtures__,testdata,docs,.claude,.git}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(#|//)')
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/gitops.XXXXXX")}"; echo "SCAN=$SCAN"
echo '# 0 CD targets, by apiVersion (a kustomize.config.k8s.io Kustomization is a build file, not Flux): name, namespace it deploys, sync policy'
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$SCAN" && cat > cd-targets.awk <<'AWK'
function v(t) { sub(/^[^:]*:[ \t]*/, "", t); sub(/[ \t]+#.*$/, "", t); gsub(/^["']|["']$/, "", t); return t }
function out() { if (api ~ /fluxcd/) au = (sp == "true") ? "suspended" : "interval"
  if (k ~ /^(Application|ApplicationSet|Kustomization|HelmRelease|GitRepo)$/ && (api !~ /^argoproj/ || k ~ /^Application/))
    printf "%s:%d: CD %s %s ns=%s automated=%s selfHeal=%s prune=%s allowEmpty=%s suspend=%s path=%s\n", FILENAME, dl, k, n, (ns == "" ? (k == "HelmRelease" ? mns : "?") : ns), au, sh, pr, ae, sp, (pa == "" ? "-" : pa)
  k = ""; n = ""; ns = ""; mns = ""; au = "no"; sh = "-"; pr = "-"; ae = "-"; sp = "-"; pa = ""; dst = 0 }
BEGIN { au = "no"; sh = "-"; pr = "-"; ae = "-"; sp = "-" }
/^---/ { out(); next }
/^apiVersion:/ { api = v($0) } /^kind:/ { k = v($0); dl = FNR }
/^  name:/ && n == "" { n = v($0) } /^  namespace:/ && mns == "" { mns = v($0) }
/^[ \t]+destination:/ { dst = 1 } dst && /^[ \t]+namespace:/ { ns = v($0); dst = 0 }
/^[ \t]+targetNamespace:/ { ns = v($0) } /^[ \t]+path:/ && pa == "" { pa = v($0) }
/^[ \t]+automated:/ { au = "yes" } /^[ \t]+selfHeal:/ { sh = v($0) } /^[ \t]+prune:/ { pr = v($0) } /^[ \t]+allowEmpty:/ { ae = v($0) } /^  suspend:/ { sp = v($0) }
END { out() }
AWK
) || echo "NOT-RUN: could not write cd-targets.awk into $SCAN: its rows below are missing, not clean"
rg -l --pcre2 -g '*.{yml,yaml}' "${X[@]}" '^\s*apiVersion:\s*["\x27]?(argoproj\.io/|kustomize\.toolkit\.fluxcd\.io/|helm\.toolkit\.fluxcd\.io/|fleet\.cattle\.io/)' . | sort | while IFS= read -r f; do awk -f "$SCAN/cd-targets.awk" "$f"; done | tee "$SCAN/cd-targets.txt"
awk '{ for (i = 1; i <= NF; i++) if ($i ~ /^ns=/) { s = substr($i, 4); if (s != "?") print s } }' "$SCAN/cd-targets.txt" | sort -u > "$SCAN/managed-ns.txt"
echo "managed namespaces: $(tr '\n' ' ' < "$SCAN/managed-ns.txt")"; [ -s "$SCAN/cd-targets.txt" ] || echo 'N/A (no GitOps controller declared in this repo): §1–§3 print N/A; an out-of-band verb is a deploy-safety-scan row'
echo '# 1 imperative verbs in CI, scripts, Makefiles: the namespace each one targets, and whether a controller manages it'
OOB='\b(?:kubectl|oc)\b[^\n|;&]*?\s(?:apply|create|edit|scale|set|patch|replace|delete|annotate|label|autoscale|rollout\s+(?:restart|undo|pause|resume))\b|\bhelm\s+(?:-\S+\s+)*(?:install|upgrade|rollback|uninstall)\b|\bargocd\s+app\s+(?:set|unset|patch|sync\b[^\n]*--(?:prune|force|local|revision))\b|\bflux\s+(?:suspend|resume)\b'
if [ ! -s "$SCAN/cd-targets.txt" ]; then echo "N/A (no GitOps controller): $(rg -c --pcre2 "${CI[@]}" "${SH[@]}" "$OOB" . | awk -F: '{ s += $NF } END { print s + 0 }') imperative lines left to deploy-safety-scan"
else rg -n --pcre2 "${CI[@]}" "${SH[@]}" "$OOB" . | "${NC[@]}" | rg -v --pcre2 '^[^:]+:\d+:\s*(?:\|\|\s*)?(?:die|echo|printf|warn|say|log|info|fail)\b' | awk -v M="$SCAN/managed-ns.txt" -v C="$SCAN/cd-targets.txt" '
  BEGIN { while ((getline l < M) > 0) m[l] = 1
          while ((getline l < C) > 0) { n = split(l, a, " "); for (i = 1; i <= n; i++) if (a[i] ~ /^ns=/) app[a[4]] = substr(a[i], 4) } }
  { l = $0; ns = "?"
    if (match(l, /create[ \t]+(namespace|ns)[ \t]+[A-Za-z0-9_.-]+/)) { ns = substr(l, RSTART, RLENGTH); sub(/.*[ \t]/, "", ns) }
    else if (match(l, /(-n|--namespace)[ =]+[A-Za-z0-9_.-]+/)) { ns = substr(l, RSTART, RLENGTH); sub(/^(-n|--namespace)[ =]+/, "", ns) }
    else if (match(l, /argocd[ \t]+app[ \t]+[a-z]+[ \t]+[A-Za-z0-9_.-]+/)) { t = substr(l, RSTART, RLENGTH); sub(/.*[ \t]/, "", t); ns = (t in app) ? app[t] : "?" }
    else if (match(l, /flux[ \t]+(suspend|resume)[ \t]+[a-z]+[ \t]+[A-Za-z0-9_.-]+/)) { t = substr(l, RSTART, RLENGTH); sub(/.*[ \t]/, "", t); ns = (t in app) ? app[t] : "?" }
    tag = (ns ~ /^(argocd|argo-cd|flux-system|kube-system)$/) ? "controller-ns" : (ns in m) ? "MANAGED" : (ns == "?") ? "unknown" : "unmanaged"
    if (l ~ /--dry-run(=client|=server)?([ \t]|$)/ && l !~ /\|[ \t]*kubectl[ \t]+apply/) tag = "dry-run"
    print tag "\tns=" ns "\t" l }' | sort; fi
echo '# 3 drift that nobody sees: selfHeal off or manual sync, joined with any OutOfSync alert (Argo metric/notification, Flux Alert)'
awk '$3 == "Application" || $3 == "ApplicationSet" { if ($7 != "selfHeal=true") print $0 "  -> NO-SELF-HEAL" }' "$SCAN/cd-targets.txt"
rg -n --pcre2 -g '*.{yml,yaml,json}' "${X[@]}" '\bargocd_app_info\b|\bsync_status\b|\bOutOfSync\b|\btrigger\.on-(sync-status-unknown|sync-failed|out-of-sync)|\bgotk_(reconcile_condition|resource_info)\b|^\s*apiVersion:\s*notification\.toolkit\.fluxcd\.io/' . | "${NC[@]}" | rg -v --pcre2 'kind:\s*Application\b' || echo 'OutOfSync alerting: none found in the repo (read the alerting repo or the controller install before a NO-ALERT row)'
echo '# routed: controller spec (infrastructure k8s-render-scan §4) and committed Secrets (security)'
awk '$0 ~ /allowEmpty=true/ || $0 ~ /prune=true/ { print "spec -> infrastructure k8s-render-scan §4: " $0 }' "$SCAN/cd-targets.txt"
rg -l --pcre2 -g '*.{yml,yaml}' "${X[@]}" '^\s*kind:\s*Secret\s*$' . | while IFS= read -r f; do rg -q --pcre2 '^\s*sops:|kind:\s*(SealedSecret|ExternalSecret)\b' "$f" || echo "secret -> security iac-scan §3 / secret-scan-method: $f"; done
echo '# 2 live drift (L tier, read-only, only on a controller context the user names; never the default kube context):'
echo '#   argocd app list -o wide · argocd app diff <app> · flux get kustomizations -A · flux diff kustomization <name> --path <dir>'
