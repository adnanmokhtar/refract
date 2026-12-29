#!/usr/bin/env bash
# pipeline-cache-scan.sh [root] : CI cache keys, the Docker layer cache, affected runs and serial chains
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

[ -n "${ZSH_VERSION:-}" ] && setopt shwordsplit nonomatch
X=(-g '!**/{node_modules,vendor,dist,build,out,target,.venv,venv,coverage,.next,.turbo,generated}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/{docs,ai,.claude,.git}/**')
CI=(--sort path --hidden -g '.github/workflows/*.{yml,yaml}' -g '**/action.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '.gitlab/**/*.{yml,yaml}' -g '.circleci/*.{yml,yaml}'
    -g '**/bitbucket-pipelines.yml' -g '**/azure-pipelines*.yml' -g '**/Jenkinsfile*' "${X[@]}")
GH=(--sort path --hidden -g '.github/workflows/*.{yml,yaml}' -g '**/action.{yml,yaml}' "${X[@]}")
BLD=(--sort path --hidden -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '.circleci/*.{yml,yaml}' -g '**/azure-pipelines*.yml' -g '**/Jenkinsfile*'
     -g '**/docker-bake.{hcl,json}' -g '**/Makefile' -g '*.sh' -g '*compose*.{yml,yaml}' "${X[@]}")
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*#')   # drops comment-only hit lines
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/pipeline-cache.XXXXXX")}"; echo "SCAN=$SCAN"
G=.claude/scripts/ci-graph.py; [ -f "$G" ] || G="$HOME/.claude/templates/repo-baseline/.claude/scripts/ci-graph.py"
echo '# 0a CI files by platform; lockfiles the keys must hash'
rg --files "${CI[@]}" . | tee "$SCAN/ci.txt"
rg --files --hidden -g '{package-lock.json,npm-shrinkwrap.json,pnpm-lock.yaml,yarn.lock,bun.lock,bun.lockb,poetry.lock,uv.lock,Pipfile.lock,requirements*.txt,Gemfile.lock,go.sum,Cargo.lock,composer.lock,gradle.lockfile,*.gradle*,pom.xml,packages.lock.json,mix.lock,pubspec.lock,Podfile.lock}' "${X[@]}" . | sort | head -20
echo '# 0b graph (GitHub Actions): CACHE-KEY-NO-HASH, CACHE-NODE-MODULES, CACHE-PREFIX-SKIP-INSTALL; exit 2 = NOT-RUN, never clean'
if rg -q '^\./\.github/workflows/' "$SCAN/ci.txt"; then python3 "$G" . --check=cache-keys; echo "ci-graph exit=$?"; else echo 'ci-graph: N/A (no GitHub workflow)'; fi
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$SCAN" && cat > cache.awk <<'AWK'
# §1 every actions/cache step: key, path, restore-keys, the install guard after it; LOCK = a lockfile in hashFiles(); ARCH = the key separates architectures
function out(c, m) { printf "%s:%d: %s %s\n", FILENAME, L, c, m }
function flush() { if (!L) return
  Q = P; gsub(/node_modules\/\.cache/, "tool-cache", Q)   # a tool's own cache, not the installed packages
  inst = (Q ~ /node_modules|\.venv|(^|[ \/])venv|vendor\/bundle|(^|[ \/])target([ \/]|$)|\.gradle\/caches\/build|site-packages|\/build([ \/]|$)|dist([ \/]|$)/)
  if (K ~ /hashFiles\(/ && K !~ /lock|shrinkwrap|go\.sum|requirements[^*]*\.txt|\.gradle|pom\.xml|Pipfile|Gemfile|composer|pubspec|Podfile|mix|pre-commit|\.tool-versions|\.nvmrc/) out("KEY-NO-LOCK", "hashFiles() names no lockfile: " K)
  if (inst && K !~ /runner\.arch|\barch\b|ARCH/ && MIXED) out("KEY-NO-ARCH", "install dir " P " keyed without runner.arch in a workflow with mixed-arch runners")
  if (inst && K !~ /version|matrix\.(node|python|ruby|go|java)|steps\.[A-Za-z_-]+\.outputs/) out("KEY-NO-RUNTIME", "install dir " P ": the key does not change when the runtime major does (native addons, venv interpreter)")
  if (K ~ /github\.(sha|run_id|run_number)/) out("KEY-PER-RUN", "a new key every run: " K (R ? " (restore-keys " R ")" : ""))
  if (inst && R != "") out("PREFIX-RESTORE-INSTALL-DIR", "install dir " P " restored by prefix " R ": read the install guard")
  L = 0; K = P = R = ""; blk = "" }
FNR == 1 { flush(); MIXED = A = B = J = 0 }
/^jobs:/ { J = 1 }
J && /^  [A-Za-z0-9_.-]+:[ \t]*$/ { flush(); MIXED = A = B = 0 }
/runs-on:|^[ \t]*-?[ \t]*(os|runner|platform)[ \t]*:|^[ \t]*(os|runner)[ \t]*:[ \t]*\[/ { n = split(tolower($0), t, /[ ,\[\]"\x27]+/)
  for (i = 1; i <= n; i++) if (t[i] ~ /arm|aarch64|macos-1[4-9]|macos-latest|graviton/) A = 1; else if (t[i] ~ /ubuntu|windows|macos-13|x64|amd64/) B = 1
  if (A && B) MIXED = 1 }
/^[ \t]*-[ \t]/ { if (L) { match($0, /^[ \t]*/); if (RLENGTH <= D) flush() } }
/uses:[ \t]*actions\/cache(\/restore|\/save)?@/ { flush(); L = FNR; match($0, /^[ \t]*-?/); D = RLENGTH - 1; if ($0 !~ /^[ \t]*-/) { D = RLENGTH - 2 } next }
L && /^[ \t]*key:/ { K = $0; sub(/^[ \t]*key:[ \t]*/, "", K); blk = "" ; next }
L && /^[ \t]*path:/ { P = $0; sub(/^[ \t]*path:[ \t]*\|?[ \t]*/, "", P); blk = "path"; next }
L && /^[ \t]*restore-keys:/ { R = $0; sub(/^[ \t]*restore-keys:[ \t]*\|?[ \t]*/, "", R); blk = "rk"; next }
L && blk == "path" && /^[ \t]+[^ \t:]+[ \t]*$/ { x = $0; gsub(/^[ \t]+|[ \t]+$/, "", x); P = P " " x; next }
L && blk == "rk" && /^[ \t]+[^:]+$/ { x = $0; gsub(/^[ \t]+|[ \t]+$/, "", x); R = R " " x; next }
L && /^[ \t]*[a-z-]+:/ { blk = "" }
END { flush() }
AWK
) || echo "NOT-RUN: could not write cache.awk into $SCAN: its rows below are missing, not clean"
echo '# 1a actions/cache steps (GitHub): lockfile in the key, arch on mixed runners, per-run keys, prefix restores of install dirs'
rg --files "${GH[@]}" . | while IFS= read -r f; do awk -f "$SCAN/cache.awk" "$f"; done
echo '# 1b install guards on cache-hit (only == / != '"'"'true'"'"' is exact-hit safe) and setup-* built-in caches (their keys hash the lockfile, OS and arch)'
rg -n --pcre2 "${GH[@]}" 'outputs\.cache-hit\b' . | rg -v --pcre2 "cache-hit\s*[!=]=\s*['\"]true['\"]" | "${NC[@]}"
rg -n --pcre2 "${GH[@]}" '(?<![\w-])(cache|package-manager-cache)\s*:\s*[\x27"]?(npm|pnpm|yarn|pip|pipenv|poetry|gradle|maven|sbt|true|false)\b' . | "${NC[@]}"
echo '# 1c other platforms: GitLab cache:key without files:, CircleCI keys without {{ checksum }}, Azure Cache@2, Bitbucket caches'
rg -n -A4 --pcre2 "${CI[@]}" -g '!.github/**' '^\s*cache:\s*$|^\s*-?\s*(restore_cache|save_cache)\s*:|^\s*-\s*task:\s*Cache@|^\s*caches:\s*$' . | rg --pcre2 '\bkey:|\bkeys:|^\S+-\d+-\s*-\s+\S|\bpaths?:|\bfiles:|\bpolicy:' \
  | awk '{ m = "" } /(key|keys):[ \t]*[^ \t]/ || /-[0-9]+-[ \t]+-[ \t]+[^ :]+[ \t]*$/ { if ($0 !~ /checksum|files|\$CI_JOB_NAME|\[[ \t]*\]/ && $0 !~ /paths?:/) m = "   <- NO-LOCKFILE-IN-KEY" } { print $0 m }'
echo '# 2 Docker layer cache: buildx cache-from/to, mode, scope, inline, local dirs; build steps per file (several images + no scope = one shared scope)'
rg -n --pcre2 "${BLD[@]}" '\bcache-(from|to)\s*[:=]|--cache-(from|to)\b|\bcache_(from|to)\s*:|\bmode=max\b|\bscope=|--no-cache(?![-\w])|\.buildx-cache\b' . | "${NC[@]}" > "$SCAN/bx.txt"
awk -F: '{ l = $0; sub(/^[^:]+:[0-9]+:/, "", l); m = ""
  if (l ~ /cache-to|cache_to/ && l ~ /type=(gha|registry|local|s3|azblob)/ && l !~ /mode=max/) m = m " MODE-MIN(default)"
  if (l ~ /type=gha/ && l !~ /scope=/) m = m " GHA-DEFAULT-SCOPE(buildkit)"
  if (l ~ /type=inline/ && l ~ /mode=max/) m = m " INLINE-MAX-IGNORED"
  if (l ~ /type=local/ && l ~ /cache-to/ && l ~ /\.buildx-cache([ ,"\x27]|$)/) m = m " LOCAL-SAME-DIR(grows)"
  print $0 (m != "" ? "   <-" m : "") }' "$SCAN/bx.txt"
rg -c --pcre2 "${BLD[@]}" 'docker/build-push-action@|\bdocker\s+(buildx\s+)?build\b|\bbake\b' . | awk -F: '$2 > 1 { print $1 ": " $2 " image builds (each needs its own scope=)" }'
echo '# 3 superseded runs (PR workflows with no concurrency) and affected detection x clone depth'
rg -l --pcre2 "${GH[@]}" '^\s{2}pull_request\s*:|^on:\s*\[?[^\n]*\bpull_request\b' . | while IFS= read -r f; do rg -q '^\s*concurrency\s*:' "$f" || echo "$f: PR workflow without concurrency"; done
rg -n --pcre2 "${CI[@]}" '\bnx\s+affected\b|nx-set-shas|\bturbo\b[^\n]*--filter=[^\n]*\[|--affected\b|\blerna\b[^\n]*--since\b|\bgit\s+diff\b[^\n]*\borigin/|tj-actions/changed-files|dorny/paths-filter' . | "${NC[@]}" > "$SCAN/aff.txt"
rg -N -o '^[^:]+' "$SCAN/aff.txt" | sort -u | while IFS= read -r f; do awk -v F="$f" '/^jobs:/ { J = 1 } J && /^  [A-Za-z0-9_.-]+:[ \t]*$/ { j = $1; sub(/:$/, "", j) }
  /fetch-depth:[ \t]*0([^0-9]|$)|GIT_DEPTH:[ \t]*["\x27]?0|git[ \t]+fetch.*(--unshallow|--depth|origin[ \t])/ { deep[j] = 1 }
  /nx[ \t]+affected|nx-set-shas|turbo.*--filter=.*\[|--affected|lerna.*--since|git[ \t]+diff.*origin\/|changed-files|paths-filter/ { n++; h[n] = FNR; hj[n] = j; ht[n] = $0 }
  END { for (i = 1; i <= n; i++) { t = ht[i]; sub(/^[ \t]+/, "", t); printf "%s:%d: job=%s deep-clone=%s :: %s\n", F, h[i], (hj[i] == "" ? "-" : hj[i]), (deep[hj[i]] ? "yes" : "NO (default fetch-depth 1)"), t } }' "$f"; done
echo '# 4 speed: static candidates (serial needs: chains with no hand-off; GitLab stage ladders with no needs:), then run timing (gh + a token)'
if rg -q '^\./\.github/workflows/' "$SCAN/ci.txt"; then python3 "$G" . --serial-chains; fi
rg '\.gitlab-ci[^/]*\.yml$|^\./\.gitlab/' "$SCAN/ci.txt" | while IFS= read -r f; do awk -v F="$f" 'function fl() { if (j != "" && !nd && !ev) nn[st == "" ? "test" : st] = 1; j = ""; st = ""; nd = ev = 0 }
  /^stages:/ { sl = FNR; s = $0; if (s ~ /\[/) { gsub(/^[^[]*\[|\].*$/, "", s); ns = split(s, o, /[ \t]*,[ \t]*/) } else il = 1; next }
  il && /^[ \t]+-[ \t]/ { x = $0; sub(/^[ \t]+-[ \t]+/, "", x); sub(/[ \t#].*/, "", x); o[++ns] = x; next }
  /^[^ \t#]/ { il = 0; fl(); if ($0 ~ /^[A-Za-z0-9_-][A-Za-z0-9_.-]*:[ \t]*$/ && $1 !~ /^(stages|variables|default|workflow|include|image|services|cache|before_script|after_script):$/) { j = $1 } }
  j != "" && /^  stage:/ { st = $2; gsub(/["\x27]/, "", st) }  j != "" && /^  needs:/ { nd = 1 }  j != "" && /^  environment:/ { ev = 1 }
  END { fl(); for (i = 1; i <= ns; i++) { gsub(/["\x27 ]/, "", o[i]); if (o[i] in nn) { c++; l = l (l == "" ? "" : ">") o[i] } }
    if (sl && c >= 3) printf "%s:%d: STAGE-LADDER stages=%d serial=%s (jobs with no needs: and no environment: wait for the whole previous stage)\n", F, sl, ns, l }' "$f"; done
if gh auth status >/dev/null 2>&1; then echo "4: gh api repos/{o}/{r}/actions/runs?per_page=100 (p50/p95 per workflow); …/runs/{id}/jobs (queue = started_at - created_at)"; else echo '4: UNREADABLE (gh not authenticated): gh api repos/{o}/{r}/actions/runs?per_page=100'; fi
echo '# R routed to security ci-security-scan §5 when installed: cache writers in outsider-startable workflows, cache restores in tag- or release-triggered workflows'
rg -l --pcre2 "${GH[@]}" '^\s{2}(pull_request_target|workflow_run|issue_comment)\s*:' . | while IFS= read -r f; do rg -n --pcre2 'actions/cache(/save)?@|(?<![\w-])cache\s*:\s*[\x27"]?(npm|pnpm|yarn|pip|pipenv|poetry|gradle|maven|sbt)\b|cache-to\s*:' "$f" | sed "s|^|$f:|"; done
rg -l --pcre2 "${GH[@]}" '^\s{4}tags\s*:|^\s{2}release\s*:|^on:\s*\[?[^\n]*\brelease\b' . | while IFS= read -r f; do rg -n --pcre2 'actions/cache(/restore)?@|(?<![\w-])cache\s*:\s*[\x27"]?(npm|pnpm|yarn|pip|pipenv|poetry|gradle|maven|sbt)\b|cache-from\s*:' "$f" | sed "s|^|$f:|"; done
