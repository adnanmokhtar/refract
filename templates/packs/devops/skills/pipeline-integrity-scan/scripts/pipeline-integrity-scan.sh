#!/usr/bin/env bash
# pipeline-integrity-scan.sh [root] : CI gates that cannot fail, lost exit codes, skipped required checks, ungated deploys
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

CI=(--hidden -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '.gitlab/**/*.{yml,yaml}' -g '.circleci/*.{yml,yaml}'
    -g '**/bitbucket-pipelines.yml' -g '**/azure-pipelines*.yml' -g '**/*.azure-pipelines.yml' -g '**/Jenkinsfile*' -g '**/*.jenkinsfile'
    -g '**/vars/*.groovy' -g '**/action.{yml,yaml}' -g '!**/{node_modules,vendor,dist,build,test,tests,__tests__,spec,e2e,fixtures,__fixtures__,testdata}/**')
GH=(--hidden -g '.github/workflows/*.{yml,yaml}' -g '**/action.{yml,yaml}' -g '!**/{node_modules,vendor,fixtures,__fixtures__,testdata}/**')
GL=(--hidden -g '**/.gitlab-ci*.yml' -g '.gitlab/**/*.{yml,yaml}' -g '!**/{node_modules,vendor,fixtures,__fixtures__,testdata}/**')
AZ=(-g '**/azure-pipelines*.yml' -g '**/*.azure-pipelines.yml' -g '!**/{node_modules,vendor,fixtures,__fixtures__,testdata}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(#|//)')   # drops YAML and Groovy comment-only lines
MUT='\b(kubectl\b[^\n|;&]*?\s(apply|set\s+image|replace|rollout\s+restart)|kustomize\s+edit\s+set\s+image|helm\s+(upgrade|install|rollback)|terraform\s+apply|tofu\s+apply|pulumi\s+up|fly\s+deploy|railway\s+up|vercel\b[^\n]*--prod|netlify\s+deploy[^\n]*--prod|npm\s+publish|pnpm\s+publish|yarn\s+npm\s+publish|twine\s+upload|cargo\s+publish|gem\s+push|docker\s+(push|buildx\s+imagetools\s+create)|crane\s+(copy|tag)|gh\s+release\s+(create|upload)|aws\s+(ecs\s+update-service|lambda\s+update-function-code|s3\s+sync)|gcloud\s+run\s+deploy|az\s+webapp\s+deploy|serverless\s+deploy|cdk\s+deploy|argocd\s+app\s+sync)\b'
G=.claude/scripts/ci-graph.py; [ -f "$G" ] || G="$HOME/.claude/templates/repo-baseline/.claude/scripts/ci-graph.py"
echo '# 0a lanes: every CI file, by platform'; rg --files "${CI[@]}" . | sort
echo '# 0b graph (GitHub Actions only): structural rows; exit 2 = NOT-RUN, never clean'
if [ -n "$(rg --files "${GH[@]}" -g '!**/action.{yml,yaml}' .)" ]; then python3 "$G" . --all ${SETTINGS_DIR:+--settings-dir="$SETTINGS_DIR"}; echo "ci-graph exit=$?"; else echo 'ci-graph: N/A (no GitHub workflow)'; fi
echo '# 1a masking: continue-on-error / allow_failure / continueOnError / || true / set +e / Jenkins catchError, returnStatus, propagate'
rg -n --pcre2 "${CI[@]}" '^\s*-?\s*(continue-on-error|allow_failure|continueOnError)\s*:\s*(true\b|\$\{\{|\{?\s*exit_codes)|\|\|\s*(true|:|exit\s+0|echo)\b|^\s*-?\s*set\s+\+e\b|\bcatchError\s*\(|\breturnStatus\s*:\s*true|\bpropagate\s*:\s*false|\bunstable\s*\(|\btrap\s+[\x27"]exit 0[\x27"]\s+ERR|\bmake\s+-k\b|--if-present\b' . | "${NC[@]}"
echo '# 1b scanner flags that zero the exit; GitLab when: manual (allow_failure defaults true)'
rg -n --pcre2 "${CI[@]}" '\bexit-code\s*:\s*[\x27"]?0\b|--exit-code[ =]0\b|--soft-fail\b|--no-fail\b|--no-exit-codes?\b|\bzizmor\b[^\n]*--format[ =]sarif|\bpoutine\b(?![^\n]*--fail-on-violation)' . | "${NC[@]}"
rg -n --pcre2 "${GL[@]}" '^\s{2,6}when\s*:\s*manual\b' . | "${NC[@]}"
echo '# 2a pipes into a filter (the producer exit is lost without pipefail); 2b risky shell overrides; 2c Azure multi-line scripts'
rg -n --pcre2 "${CI[@]}" '(?<![|>])\|(?!\|)\s*(tee|grep|head|tail|sed|awk|jq|sort|uniq|cut|xargs)\b' . | "${NC[@]}"
rg -n --pcre2 "${CI[@]}" '^\s*-?\s*shell\s*:\s*(sh|bash\s+\{0\}|bash\s+-e\s+\{0\}|sh\s+-e\s+\{0\})\s*$' . | "${NC[@]}"
rg -n --pcre2 "${AZ[@]}" '^\s*-?\s*(script|bash)\s*:\s*[|>]' .
echo '# 3 required-check skips: workflow path/branch filters, job if: on actor/label/draft/event, merge_group; GitLab rules:changes, needs:optional'
rg -n --pcre2 "${GH[@]}" '^\s{4}(paths|paths-ignore|branches-ignore)\s*:|^\s{4}if\s*:.*\b(github\.actor|labels|draft|github\.event_name|github\.head_ref)\b|^\s{2}merge_group\s*:' . | "${NC[@]}"
rg -n --pcre2 "${GL[@]}" '^\s*-?\s*changes\s*:|\bcompare_to\s*:|\boptional\s*:\s*true\b' . | "${NC[@]}"
echo '# 4a deploy / publish verbs; 4b gate bypasses (empty needs, status functions, always-run, workflow_run, Jenkins post blocks)'
rg -n --pcre2 "${CI[@]}" "$MUT" . | "${NC[@]}"
rg -n --pcre2 "${CI[@]}" '\b(needs|dependsOn)\s*:\s*\[\s*\]|\boptional\s*:\s*true\b|\bif\s*:[^\n]*(always\(\)|!\s*cancelled\(\)|success\(\)\s*\|\|\s*failure\(\))|\bcondition\s*:\s*(always\(\)|succeededOrFailed\(\))|^\s*-?\s*when\s*:\s*always\b|^\s{2}workflow_run\s*:' . | "${NC[@]}"
rg -n --pcre2 -g '**/Jenkinsfile*' -g '**/*.jenkinsfile' -g '!**/{node_modules,vendor,fixtures,__fixtures__,testdata}/**' '^\s*(always|cleanup|unstable|changed)\s*\{' . | "${NC[@]}"
echo '# 5 refs from inputs; deploy workflows on any branch; free-text dispatch inputs'
rg -n --pcre2 "${CI[@]}" '\bref\s*:\s*\$\{\{\s*(github\.event\.)?inputs\.|\bbranches\s*:\s*\[?\s*[\x27"]\*\*?[\x27"]|^\s{6,8}(ref|branch|sha|tag|version|image)\s*:\s*$' . | "${NC[@]}"
echo '# 6 unbounded deploy waits; non-GitHub CI files with no timeout key at all'
rg -n --pcre2 "${CI[@]}" '\b(kubectl\b[^\n|;&]*?\srollout\s+status|(kubectl\s+)?argo\s+rollouts\s+status|helm\s+(upgrade|install)\b[^\n]*--wait)\b(?![^\n]*--timeout)' . | "${NC[@]}"
rg --files-without-match --pcre2 "${CI[@]}" -g '!.github/**' -g '!**/action.{yml,yaml}' '^\s*-?\s*(timeout|timeoutInMinutes|no_output_timeout|max-time)\s*:|\btimeout\s*\(' .
echo '# 7 matrix exclude lists and dynamic matrices (the graph checks them against .nvmrc / engines / requires-python)'
rg -n --pcre2 "${CI[@]}" '^\s*exclude\s*:|\bfromJSON\(\s*needs\.' . | "${NC[@]}"
echo '# 8 schedules'
rg -n --pcre2 "${CI[@]}" '^\s*-?\s*cron\s*:|\bcron\s*\(\s*[\x27"]|^\s*schedules\s*:' . | "${NC[@]}"

if [ ! -d .claude/skills/ci-security-scan ] && [ ! -d .claude/skills/iac-scan ]; then
W=(--hidden -g '.github/workflows/*.{yml,yaml}' -g '**/action.{yml,yaml}' -g '!**/{node_modules,vendor,fixtures,__fixtures__,testdata}/**')
INJ='\$\{\{(?:(?!\}\}).)*?(?:\bgithub\.event\s*\[|\bgithub\.event\.(?:issue|pull_request|comment|review|review_comment|discussion|discussion_comment|head_commit|commits|pages|workflow_run|inputs|release|merge_group|check_run|check_suite|deployment|client_payload)\b|\bgithub\.head_ref\b|(?<![\w.])inputs\.|(?<![\w.])env\.|\bsteps\.[\w-]+\.outputs\.|\bneeds\.[\w-]+\.outputs\.|(?<![\w.])matrix\.)(?:(?!\}\}).)*\}\}'
rg -n -o --pcre2 "${W[@]}" "$INJ" . | rg -v --pcre2 ':\$\{\{\s*github\.event\.[\w.]+\.(?:number|id)\s*\}\}$'   # F1 per match: an integer on the line no longer hides a title
rg -n --pcre2 "${W[@]}" 'permissions:\s*write-all|\b(contents|packages|id-token|actions|pull-requests|deployments|security-events|statuses|checks|issues|attestations|pages|discussions|repository-projects)\s*:\s*write\b' . | "${NC[@]}"
rg -n --pcre2 "${W[@]}" '^\s{2}(pull_request_target|workflow_run|issue_comment|pull_request_review_comment|discussion_comment)\s*:|refs/pull/|allow-unsafe-pr-checkout\s*:\s*true|\bgh\s+pr\s+checkout\b|\bgit\s+fetch\b[^\n]*\bpull/|merge_commit_sha|head\.repo\.full_name|github\.event\.pull_request\.head\.(sha|ref)\b' . | "${NC[@]}"
rg -n --pcre2 "${W[@]}" '^\s*(container|image)\s*:\s*[\x22\x27]?(?!\$\{\{)(?![^\n]*@sha256:)[\w./-]+(:[\w.-]+)?[\x22\x27]?\s*$|\buses\s*:\s*[\x22\x27]?docker://(?![^\n]*@sha256:)' . | "${NC[@]}"
[ -n "$(rg --files "${W[@]}" .)" ] && python3 "$G" . --check=pin-priv
else echo 'F: skipped (security pack installed: ci-security-scan / iac-scan § 5 own these classes)'; fi
