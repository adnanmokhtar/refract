#!/usr/bin/env bash
# ci-security-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash ci-security-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{fixtures,__fixtures__,testdata,examples}/**' -g '!.git/**')
W=(--hidden -g '**/.github/workflows/*.y*ml' -g '**/action.y*ml' "${X[@]}")
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*#')
G=(--hidden -g '.gitlab-ci.yml' -g '*.gitlab-ci.yml' -g '**/.gitlab/**/*.y*ml' "${X[@]}")
CIG="${CIG:-.claude/scripts/ci-graph.py}"
TRIG='^(on:\s*\[?[^\n#]*?\b|\s{2}-?\s*)(pull_request_target|workflow_run|issue_comment|pull_request_review_comment|pull_request_review|discussion_comment|discussion|issues|workflow_dispatch|repository_dispatch|workflow_call)\b(?!\s*:\s*(write|read|none)\b)'
EXT='^(on:\s*\[?[^\n#]*?\b|\s{2}-?\s*)(pull_request_target|workflow_run|issue_comment|pull_request_review_comment|pull_request_review|discussion_comment|discussion|issues)\b(?!\s*:\s*(write|read|none)\b)'

# 0. Inventory per platform (decides every N/A), then the files a privileged trigger starts.
h 0a 'CI files per platform'
rg --files --hidden "${X[@]}" . | rg --pcre2 '(^|/)(\.github/workflows/[^/]+\.ya?ml|action\.ya?ml|\.github/dependabot\.ya?ml|renovate\.json5?|\.?gitlab-ci\.yml|[^/]+\.gitlab-ci\.yml|\.circleci/config\.ya?ml|bitbucket-pipelines\.yml|azure-pipelines[^/]*\.ya?ml|Jenkinsfile[^/]*|[^/]+\.jenkinsfile|vars/[^/]+\.groovy)$'
h 0b 'triggers that hold power or take outside input'
rg -n --pcre2 "${W[@]}" "$TRIG" . | "${NC[@]}"

# 1. Privileged trigger × untrusted code. 1a every way PR code reaches the runner, in privileged-trigger files only;
#    1b comment triggers with no author check in the file; 1c label gates, artifact sinks and dispatch chains to read.
h 1a 'pull request code in a privileged workflow'
rg -l --null --pcre2 "${W[@]}" "$EXT" . | xargs -0 -r rg -H -n --pcre2 'ref:\s*[\x22\x27]?\$\{\{\s*github\.(event\.pull_request\.head\.(sha|ref)|head_ref|event\.workflow_run\.head_(sha|branch))|refs/pull/|\bpull/\$\{\{|allow-unsafe-pr-checkout:\s*true|\bgh\s+pr\s+checkout\b|\bgit\s+fetch\b[^\n]*\bpull/|\bmerge_commit_sha\b|repository:\s*[\x22\x27]?\$\{\{\s*github\.event\.(pull_request\.head\.repo|workflow_run\.head_repository)\.full_name' | "${NC[@]}"
h 1b 'comment triggers with no author check'
rg -l --null --pcre2 "${W[@]}" '^(on:\s*\[?[^\n#]*?\b|\s{2}-?\s*)(issue_comment|pull_request_review_comment|discussion_comment)\b' . | xargs -0 -r rg --files-without-match 'author_association|getCollaboratorPermissionLevel|/collaborators/[^\s/]+/permission'
h 1c 'label gates, artifact downloads, dispatch chains'
rg -n --pcre2 "${W[@]}" 'types:\s*\[[^\]\n]*\blabeled\b|\b(download-artifact|action-download-artifact)@|\bgh\s+run\s+download\b|\bgh\s+workflow\s+run\b|\bcreateWorkflowDispatch\b|\bactions:\s*write\b|\bgit\s+push\b[^\n]*(--tags|\borigin\s+v\d)' . | "${NC[@]}"

# 2. Expression injection. 2a every tainted context, ONE MATCH PER LINE OF OUTPUT (-o), so an integer beside a title no
#    longer hides it; the filter then drops matches that are only an integer/enum/boolean field (finding-verification § 4 CIP1).
INJ='\$\{\{(?:(?!\}\}).)*?(?:\bgithub\.event\s*\[|\bgithub\.event\.(?:issue|pull_request|comment|review|review_comment|discussion|discussion_comment|head_commit|commits|pages|workflow_run|inputs|release|merge_group|check_run|check_suite|deployment|client_payload)\b|\bgithub\.head_ref\b|(?<![\w.])inputs\.|(?<![\w.])env\.|\bsteps\.[\w-]+\.outputs\.|\bneeds\.[\w-]+\.outputs\.|(?<![\w.])matrix\.)(?:(?!\}\}).)*\}\}'
h 2a 'outside text in expressions, one per line'
rg -n -o --pcre2 "${W[@]}" "$INJ" . | rg -v --pcre2 ':\$\{\{\s*github\.event\.[\w.]+\.(?:number|id|run_number|run_attempt|conclusion|fork|draft|merged)\s*\}\}$|:\$\{\{(?:(?!&&|\|\|)[^}])*(?:==|!=)(?:(?!&&|\|\|)[^}])*\}\}$'
#    2b values written to GITHUB_ENV / GITHUB_PATH / GITHUB_OUTPUT, and loader variables set from an expression;
#    2c the units a caller feeds (composite actions, reusable workflows, local `uses: ./`) and matrices built from outputs.
h 2b 'values written to the job environment; loader variables'
rg -n --pcre2 "${W[@]}" '>>\s*[\x22\x27]?\$\{?(GITHUB_ENV|GITHUB_PATH|GITHUB_OUTPUT)\b|^\s*(LD_PRELOAD|LD_LIBRARY_PATH|BASH_ENV|NODE_OPTIONS|PYTHONPATH|PERL5OPT|RUBYOPT|GIT_SSH_COMMAND|GIT_ASKPASS)\s*:[^\n]*\$\{\{' . | "${NC[@]}"
h 2c 'composite actions, reusable workflows, matrices from outputs'
rg -n --pcre2 "${W[@]}" '^\s*using:\s*[\x22\x27]?composite|^\s{2}workflow_call\s*:|^\s*-?\s*uses:\s*[\x22\x27]?\./|fromJSON\(\s*(needs|steps)\.|\boutputs\.(all_)?(changed|modified|added|deleted|renamed)_files\b' . | "${NC[@]}"

# 3. AI agents in CI: the agent step, its tool and user allow-lists, CLIs driven from run:.
h 3 'AI agents in CI and their allow-lists'
rg -n --pcre2 "${W[@]}" 'uses:\s*[\x22\x27]?(anthropics/claude-code-(base-)?action|google-github-actions/run-gemini-cli|openai/codex-action|actions/ai-inference|[\w-]+/[\w-]*(claude|gemini|codex|copilot|llm|gpt|openai|ai-agent)[\w-]*)@|\b(claude|gemini|codex|aider|opencode)\b\s+(-p|--print|exec|run)\b|--dangerously-skip-permissions|--yolo\b|\ballowed_?[tT]ools\b|\bclaude_args\s*:|\ballowed_non_write_users\s*:|\ballow-users\s*:' . | "${NC[@]}"

# 4. Pinning × privilege. 4a the graded rows (job permissions, secrets, environment joined to each mutable uses:);
#    4b every non-SHA uses: (ledger); 4c images with no digest (IR-S6); 4d tools fetched at a moving version;
#    4e actions with a known compromise or archived upstream; 4f Dependabot that runs external code, no actions bot.
h 4a 'mutable actions joined to the job'\''s power'
[ -n "$(rg --files "${W[@]}" .)" ] && { python3 "$CIG" . --check=pin-priv; echo "ci-graph exit $? (0 clean, 1 rows, 2 NOT-RUN)"; }
h 4b 'every action not pinned to a commit'
rg -n --pcre2 "${W[@]}" '^\s*-?\s*uses:\s*[\x22\x27]?(?!\./|docker://)[^@\s]+@(?![0-9a-f]{40}\b)\S+' . | "${NC[@]}"
h 4c 'images with no digest'
rg -n --pcre2 "${W[@]}" '^\s*(container|image)\s*:\s*[\x22\x27]?(?!\$\{\{)(?![^\n]*@sha256:)[\w./-]+(:[\w.-]+)?[\x22\x27]?\s*$|\buses\s*:\s*[\x22\x27]?docker://(?![^\n]*@sha256:)' . | "${NC[@]}"
h 4d 'tools fetched at a moving version'
rg -n --pcre2 "${W[@]}" '\b(curl|wget)\b[^\n|]*\|\s*(sudo\s+)?(ba|z|da)?sh\b|\b((ba|z)?sh|source)\s+<\(\s*(curl|wget)\b|\bnpx\s+(-y\s+)?(@[\w.-]+/)?[\w.-]+@latest\b|\bversion\s*:\s*[\x22\x27]?latest\b' . | "${NC[@]}"
h 4e 'actions with a known compromise or archived'
rg -n --pcre2 "${W[@]}" 'uses:\s*[\x22\x27]?(tj-actions/changed-files|reviewdog/action-setup|aquasecurity/(trivy-action|setup-trivy)|actions-cool/(issues-helper|maintain-one-comment)|actions/(create-release|upload-release-asset)|actions-rs/[\w-]+)@' . | "${NC[@]}"
h 4f 'Dependabot running outside code; no bot for pins'
rg -n --hidden -g '**/.github/dependabot.y*ml' "${X[@]}" 'insecure-external-code-execution:\s*allow' . ; rg -q --hidden -g '**/.github/dependabot.y*ml' -g '**/renovate.json*' -g '**/.github/renovate.json*' "${X[@]}" 'github-actions|pinGitHubActionDigests|config:best-practices' . || echo 'no bot keeps action pins fresh (dependabot github-actions / renovate)'

# 5. Cache and artifact trust. 5a cache writers in privileged-trigger files (they save into the default-branch scope);
#    5b cache readers in release/tag workflows; 5c the workspace or hidden files uploaded as an artifact.
CACHE='\bactions/cache(/save)?@|^\s*cache\s*:\s*[\x22\x27]?\w|\bcache-to\s*:[^\n]*type=gha|\benable-cache\s*:\s*true|\brust-cache@|\bbundler-cache\s*:\s*true|\bsetup-gradle@'
h 5a 'cache writers in outsider-startable files'
rg -l --null --pcre2 "${W[@]}" "$EXT" . | xargs -0 -r rg -H -n --pcre2 "$CACHE" | "${NC[@]}"
h 5b 'cache readers in release workflows'
rg -l --null --pcre2 "${W[@]}" '^\s{2}(release|registry_package)\s*:|^\s{4}tags\s*:' . | xargs -0 -r rg -H -n --pcre2 "$CACHE" | "${NC[@]}"
h 5c 'whole workspace or hidden files uploaded'
rg -n -U --pcre2 "${W[@]}" 'upload-artifact@[^\n]*\n(?:[^\n]*\n){0,6}?\s+path:\s*[\x22\x27]?(\.|\./|\$\{\{\s*github\.workspace\s*\}\})[\x22\x27]?\s*$|include-hidden-files:\s*true' .

# 6. Credentials and OIDC. 6a the whole secrets context, derived (unmasked) values, inherit; 6b long-lived publish
#    and cloud tokens; 6c secrets on argv, echoed or traced; 6d write scopes, any form (IR-S4) and files with no
#    permissions block; 6e workflow-level id-token; 6f checkouts that keep their token (awk).
h 6a 'whole secrets context, derived values, inherit'
rg -n --pcre2 "${W[@]}" 'toJSON\(\s*secrets\s*\)|\bsecrets\s*\[|fromJSON\(\s*secrets\.|\bsecrets:\s*inherit\b' . | "${NC[@]}"
h 6b 'long-lived publish and cloud tokens'
rg -n --pcre2 "${W[@]}" '\b(NPM_TOKEN|NODE_AUTH_TOKEN|PYPI_(API_)?TOKEN|TWINE_PASSWORD|CARGO_REGISTRY_TOKEN|GEM_HOST_API_KEY|NUGET_API_KEY|AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY|AZURE_CREDENTIALS|GCP_SA_KEY|GOOGLE_CREDENTIALS)\b\s*:\s*[\x22\x27]?\$\{\{\s*secrets\.|\bpassword\s*:\s*[\x22\x27]?\$\{\{\s*secrets\.(?!GITHUB_TOKEN\b)' . | "${NC[@]}"
h 6c 'secrets on a command line, echoed or traced'
rg -n --pcre2 "${W[@]}" '\b(echo|printf|cat)\b[^\n]*\$\{\{\s*secrets\.|\s(--password|--token|-p)\s+[\x22\x27]?\$\{\{\s*secrets\.|\bset\s+-[a-z]*x|ACTIONS_(STEP|RUNNER)_DEBUG|\bprintenv\b' . | "${NC[@]}"
h 6d 'write scopes'
rg -n --pcre2 "${W[@]}" 'permissions:\s*write-all|\b(contents|packages|id-token|actions|pull-requests|deployments|security-events|statuses|checks|issues|attestations|pages|discussions|repository-projects)\s*:\s*write\b' . | "${NC[@]}"
h 6d2 'workflows with no permissions block'
rg --files-without-match --hidden -g '**/.github/workflows/*.y*ml' "${X[@]}" '^\s*permissions\s*:' .
h 6e 'id-token at workflow level'
rg -n -U --pcre2 "${W[@]}" '^permissions:\s*(\{[^}\n]*\bid-token:\s*write|\n(?:[ \t]+[\w-]+:[^\n]*\n)*?[ \t]+id-token:\s*write)' .
h 6f 'checkouts that keep the token'
rg -l "${W[@]}" 'actions/checkout@' . | xargs -r awk 'function f() { if (c && !k) print cf ":" c ": checkout keeps its token in .git/config"; c = 0 } FNR == 1 { f() }
  /^ *[^ #]/ { match($0, /^ */); if (c && (RLENGTH < i || (RLENGTH == i && /^ *- /))) f() } /persist-credentials: *false/ { k = 1 }
  /uses: *actions\/checkout@/ { f(); c = FNR; cf = FILENAME; k = 0; match($0, /^ */); i = /^ *- / ? RLENGTH : RLENGTH - 2 } END { f() }'

# 7. Gates an attacker can pass: actor bot checks, string contains(), always-true if:, workflows that merge or approve.
h 7 'gates an attacker can pass'
rg -n --pcre2 "${W[@]}" '\bgithub\.(actor|triggering_actor)\s*[!=]=|contains\(\s*[\x22\x27][^\x22\x27]*[\x22\x27]\s*,\s*github\.|^\s*if:\s*[|>]|^\s*if:\s*[\x22\x27]?\$\{\{(?:(?!\}\}).)*\}\}\s*\S|\bgh\s+pr\s+(merge\b[^\n]*--auto|review\b[^\n]*--approve)|enable-pull-request-automerge@|dependabot/fetch-metadata@' . | "${NC[@]}"

# 8. Runners and rogue workflows: non-GitHub-hosted labels, exfiltration shapes, discussion triggers, workflow history.
h 8 'non-hosted runners and exfiltration shapes'
rg -n --pcre2 "${W[@]}" '^\s*runs-on\s*:\s*\[?\s*[\x22\x27]?(?!ubuntu-|windows-|macos-|\$\{\{)[\w-]+|curl[^\n]*\s(-d|--data[\w-]*|-F|-T)\s[^\n]*\$\{\{\s*(secrets\.|toJSON\(\s*secrets)|webhook\.site|requestbin|pipedream\.net|ngrok(-free)?\.(io|app)|discord(app)?\.com/api/webhooks|base64[^\n]*\$\{\{\s*secrets\.|^\s{2}discussion\s*:|^on:\s*[^\n]*\bdiscussion\b' . | "${NC[@]}"
h 8b 'last 40 commits to workflows'
git log --format='%h %ad %an <%ae> %s' --date=short -n 40 -- .github/workflows .github/actions 2>/dev/null

# 9. Other platforms (no scanner covers them; grep + read owns them). 9a GitLab: eval / sh -c of MR and commit text,
#    pre-templated inputs, includes with no pinned ref or integrity, images, shared caches, public artifacts, forwarded
#    variables; 9b CircleCI; 9c Bitbucket; 9d Azure; 9e Jenkins.
h 9a 'GitLab: outside text reaching a shell'
rg -n --pcre2 "${G[@]}" '\b(eval|sh\s+-c|bash\s+-c)\b[^\n]*\$\{?CI_(MERGE_REQUEST_\w+|COMMIT_(MESSAGE|TITLE|DESCRIPTION|BRANCH|REF_NAME|TAG_MESSAGE)|EXTERNAL_PULL_REQUEST_\w+)|(?<![\x22\w])\$\{?CI_(MERGE_REQUEST_(TITLE|DESCRIPTION|SOURCE_BRANCH_NAME)|COMMIT_(MESSAGE|TITLE|DESCRIPTION|BRANCH|REF_NAME))\b(?![\w}]*\x22)|\$\[\[\s*inputs\.[\w-]+' . | "${NC[@]}"
h 9a2 'GitLab: includes, images, caches, artifacts'
rg -n -A3 --pcre2 "${G[@]}" '^\s*-?\s*(project|remote|component|template)\s*:|^\s*(image|name)\s*:\s*[\x22\x27]?(?![^\n]*@sha256:)[\w./-]+(:[\w.-]+)?[\x22\x27]?\s*$|\bunprotect\s*:\s*true|\bfallback_keys\s*:|^\s*public\s*:\s*true|\baccess\s*:\s*[\x22\x27]?all\b|\bpipeline_variables\s*:\s*true' . | "${NC[@]}"
h 9b 'CircleCI'
rg -n --pcre2 --hidden -g '**/.circleci/*.y*ml' "${X[@]}" '^\s+[\w-]+:\s*[\w-]+/[\w-]+@(volatile|dev:\S+|\d+(\.\d+)?)\s*$|<<\s*(pipeline\.(git\.(branch|tag|revision)|trigger_parameters\.[\w.]+)|parameters\.[\w-]+)\s*>>|^\s*-?\s*image\s*:\s*(?![^\n]*@sha256:)\S+' . | "${NC[@]}"
h 9c 'Bitbucket'
rg -n --pcre2 --hidden -g '**/bitbucket-pipelines.yml' "${X[@]}" '^\s*-?\s*pipe\s*:\s*\S+:(\d+|latest)\s*$|^\s*image\s*:\s*(?![^\n]*@sha256:)\S+|^\s{2}pull-requests\s*:|\becho\b[^\n]*\$\{?\w*(SECRET|TOKEN|PASSWORD|KEY)\w*' . | "${NC[@]}"
h 9d 'Azure Pipelines'
rg -n -A4 --pcre2 --hidden -g '**/azure-pipelines*.y*ml' -g '**/.azure*/**/*.y*ml' "${X[@]}" '##vso\[task\.(setvariable|prependpath)|^\s*-?\s*(script|bash|pwsh|powershell)\s*:[^\n]*\$\((System\.PullRequest\.\w+|Build\.SourceVersionMessage|Build\.SourceBranch(Name)?|Build\.RequestedFor)\)|persistCredentials\s*:\s*true|^\s*-?\s*repository\s*:\s*\w|^\s*(container|image)\s*:\s*(?![^\n]*@sha256:)[\w./-]+(:[\w.-]+)?\s*$' . | "${NC[@]}"
h 9e 'Jenkins'
rg -n --pcre2 --hidden -g 'Jenkinsfile*' -g '*.jenkinsfile' -g '**/vars/*.groovy' "${X[@]}" '\b(sh|bat|powershell|pwsh)\s*\(?\s*(script:\s*)?"[^"\n]*\$\{?(env\.(CHANGE_\w+|BRANCH_NAME|TAG_NAME|GIT_\w+)|params\.\w+|\w*(TOKEN|PASS\w*|SECRET|KEY)\b)|@Library\(\s*[\x27\x22][^\x27\x22]+@(master|main|develop|[a-z][\w/-]*)[\x27\x22]|\blibrary\s*\(?\s*[\x27\x22][^\x27\x22]+@(master|main)|\btrust(Everybody|Everyone|Contributors)\b|^\s*agent\s+any\b' . | "${NC[@]}"
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
