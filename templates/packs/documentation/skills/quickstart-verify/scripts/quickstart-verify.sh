#!/usr/bin/env bash
# quickstart-verify.sh [root] : the setup steps in order, then the same steps in a throwaway offline container (NO_EXEC=1 skips it, NETWORK=1 allows installs)
# Every row is a candidate, never a finding. A § or number that opens a row is the class in SKILL.md.
# A tool or lane that did not run prints NOT-RUN, BLOCKED or N/A with the reason: that is never a clean result.
# Writes nothing into the root; working files go to a new folder under $TMPDIR. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
here="$(cd "$(dirname "$0")" && pwd)"
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || echo "NOT-RUN: ripgrep (rg) is not installed: every search below prints BLOCKED. Read the files with the questions in SKILL.md."

export KUBECONFIG="${TMPDIR:-/tmp}/qv-empty-kubeconfig"; : > "$KUBECONFIG"
DC="${DC:-$here/../../doc-drift-scan/scripts/doc-claims.py}"; NETWORK="${NETWORK:-}"; NO_EXEC="${NO_EXEC:-}"
OUT="$(mktemp -d "${TMPDIR:-/tmp}/quickstart.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0 CI=true DO_NOT_TRACK=1; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2) — never 0 hits"; }
DOCS="${DOCS:-$(rg --files -g '{README,CONTRIBUTING,INSTALL,DEVELOPMENT,SETUP,GETTING_STARTED}*.md' -g 'docs/**/{setup,getting-started,installation,install,development,quickstart}*.md' -g '!**/node_modules/**' -g '!docs/v[0-9]*/**' . | tr '\n' ',' | sed 's/,$//')}"; echo "setup docs: ${DOCS:-none}"
# 1a. The steps: every shell command under a setup heading, in order, classified (never executed here).
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$OUT" && cat > steps.py <<'PY'
import re, sys
H = re.compile(r'^(#{1,4})\s+(.*)$'); F = re.compile(r'^\s*(`{3,}|~{3,})\s*([\w-]*)')
SETUP = re.compile(r'(?i)quick ?start|getting started|set ?up|install|development|local|running|prerequisite|requirement')
K = [('live-infra', r'^(kubectl|helm|kustomize|aws|gcloud|az|terraform|pulumi|flyctl|vercel|netlify|heroku|doctl|eksctl)\b'),
     ('publish', r'^(npm|pnpm|yarn) publish|^docker (push|buildx .*--push)|^git push|^twine upload|^cargo publish|^gh release'),
     ('service', r'^docker[- ]compose\b.*\bup\b|^docker run\b'), ('env', r'^(cp|copy)\s+\S*\.env|^export\s+\w+=|^\w+=\S* *$'),
     ('install', r'^(pnpm|npm|yarn|bun) (i|install|ci)\b|^(pip|pip3) install|^uv (sync|pip)|^poetry install|^pdm install|^go mod download|^cargo (fetch|build)|^bundle install|^composer install|^dotnet restore|^corepack '),
     ('external', r'https?://(?!localhost|127\.0\.0\.1|0\.0\.0\.0)'), ('destructive', r'\brm -rf /|\bdrop (database|table)\b|--force\b|\bprune\b'),
     ('migrate', r'migrat|seed|db:'), ('smoke', r'^(curl|wget|http|open)\b')]
for doc in [d for d in sys.argv[1].split(',') if d]:
    lv, on, inf, buf = 0, False, False, ''
    for n, line in enumerate(open(doc, encoding='utf-8', errors='replace'), 1):
        m, f = H.match(line), F.match(line)
        if m and not inf:
            l = len(m.group(1)); on = bool(SETUP.search(m.group(2))) or (on and l > lv); lv = l if SETUP.search(m.group(2)) else lv
        elif f:
            inf = not inf; sh = f.group(2) in ('', 'bash', 'sh', 'shell', 'zsh', 'console', 'terminal')
        elif inf and on and sh and line.strip() and not line.lstrip().startswith('#'):
            c = re.sub(r'^\s*[$>] ', '', line.rstrip('\n')).strip(); buf += c[:-1] + ' ' if c.endswith('\\') else c
            if not c.endswith('\\'):
                for part in [p.strip() for p in re.split(r'\s*&&\s*', buf) if p.strip()]:
                    kind = next((k for k, r in K if re.search(r, part, re.I)), 'run')
                    print('%s\t%d\t%s\t%s' % (doc, n, kind, part))
                buf = ''
PY
) || echo "NOT-RUN: could not write steps.py into $OUT: its rows below are missing, not clean"
python3 -I "$OUT/steps.py" "$DOCS" > "$OUT/steps.tsv"
echo "steps: $(wc -l < "$OUT/steps.tsv" | tr -d ' ')"; cut -f3 "$OUT/steps.tsv" | sort | uniq -c
# 1b. Corroboration: the drift lanes on the same docs (scripts §2, versions and tools §1, env §4).
[ -f "$DC" ] && { python3 -I "$DC" . --lanes=scripts,flags,paths,versions,tools,env --docs="$DOCS" > "$OUT/claims.tsv" 2> "$OUT/ledger.txt"; echo "doc-claims exit $? (0 clean · 1 candidates · 2 BLOCKED)"; cut -f3,5,6,7 "$OUT/claims.tsv"; } || echo "corroboration UNVERIFIED (doc-drift-scan not installed)"
# 1c. Tools the steps call that the prerequisites never name (§1), and the services they assume (§3).
cut -f4 "$OUT/steps.tsv" | awk '{print $1}' | sort | uniq -c | sort -rn       # every tool a step calls: each must be in the image or in the doc's prerequisites
awk -F'\t' '$3=="service"&&!s[$1]{s[$1]=1; if(e[$1]) print "§3 candidate (static): " e[$1] " runs before " $1 ":" $2 " starts the service"} ($3=="migrate"||$3=="run")&&!s[$1]&&!e[$1]{e[$1]=$1":"$2" "$4}' "$OUT/steps.tsv"
( cd "$OUT" && cat > undeclared.py <<'PY'
import re, sys
BUILTIN = {'cd', 'cp', 'copy', 'export', 'echo', 'cat', 'mkdir', 'ls', 'source', '.', 'set', 'mv', 'sh', 'bash', 'curl', 'open'}
steps = [l.rstrip('\n').split('\t') for l in open(sys.argv[1]) if l.strip()]
prose = {d: re.sub(r'(?ms)^\s*(`{3,}|~{3,}).*?^\s*\1', '', open(d, encoding='utf-8', errors='replace').read()).lower() for d in {s[0] for s in steps}}
seen, first_env = set(), {}
for d, n, k, c in steps:
    tool = c.split()[0]
    if k == 'env' and d not in first_env: first_env[d] = int(n)
    if tool in BUILTIN or (d, tool) in seen: continue
    seen.add((d, tool))
    if not re.search(r'\b' + re.escape(tool.lower()) + r'\b', prose[d]): print('§1 candidate (static): %s:%s `%s` — the doc never names `%s` outside a fence' % (d, n, c, tool))
for d, n, k, c in steps:
    if k in ('migrate', 'run') and d in first_env and int(n) < first_env[d]: print('§3 candidate (static): %s:%s `%s` runs before %s:%d creates the env file' % (d, n, c, d, first_env[d]))
PY
) || echo "NOT-RUN: could not write undeclared.py into $OUT: its rows below are missing, not clean"
python3 -I "$OUT/undeclared.py" "$OUT/steps.tsv"
rg -n --pcre2 '^\s*(?:services:|\s{2}\w[\w-]*:\s*$)|\b(?:DATABASE_URL|REDIS_URL|AMQP_URL)\b' -g 'docker-compose*.{yml,yaml}' -g 'compose*.{yml,yaml}' -g '.env.example' . | head -20; ck 1c $?
# 2. The container lane (skipped with NO_EXEC=1; blocked with no runtime, no pin, or an image that is not local without NETWORK=1).
if [ -n "$NO_EXEC" ]; then echo "container lane NOT-RUN (--no-exec)"; elif ! docker info >/dev/null 2>&1; then echo "container lane blocked (no container runtime)"; else
  IMG=""; [ -f .devcontainer/devcontainer.json ] && IMG=$(python3 -I -c 'import json,re;t=re.sub(r"(?m)^\s*//.*$","",open(".devcontainer/devcontainer.json").read());print(json.loads(t).get("image",""))' 2>/dev/null)
  [ -z "$IMG" ] && [ -f .nvmrc ] && IMG="node:$(tr -d 'v \n' < .nvmrc)-bookworm-slim"
  [ -z "$IMG" ] && [ -f .python-version ] && IMG="python:$(cut -d. -f1,2 .python-version | tr -d '\n')-slim"
  [ -z "$IMG" ] && [ -f go.mod ] && IMG="golang:$(awk '/^go /{print $2; exit}' go.mod)"
  [ -z "$IMG" ] && [ -f Dockerfile ] && IMG=$(awk 'toupper($1)=="FROM"{print $2; exit}' Dockerfile)
  if [ -z "$IMG" ]; then echo "container lane blocked (no runtime pin: the image is never guessed)"
  elif ! docker image inspect "$IMG" >/dev/null 2>&1 && { [ -z "$NETWORK" ] || ! docker pull -q "$IMG" >/dev/null; }; then echo "container lane blocked (image $IMG not local; pulling needs NETWORK=1)"
  else CTR="qv-$(python3 -I -c 'import secrets;print(secrets.token_hex(2))')"; NET="$CTR-net"; docker network create --internal "$NET" >/dev/null
    docker run -d --rm --name "$CTR" --network "$NET" --security-opt no-new-privileges --pids-limit 512 --memory 4g -w /work \
      -e CI=true -e DO_NOT_TRACK=1 -e NEXT_TELEMETRY_DISABLED=1 -e TURBO_TELEMETRY_DISABLED=1 -e STORYBOOK_DISABLE_TELEMETRY=1 -e DOTNET_CLI_TELEMETRY_OPTOUT=1 -e REDOCLY_TELEMETRY=off \
      -e KUBECONFIG=/dev/null -e AWS_CONFIG_FILE=/dev/null -e AWS_SHARED_CREDENTIALS_FILE=/dev/null -e CLOUDSDK_CONFIG=/nonexistent -e AZURE_CONFIG_DIR=/nonexistent \
      --entrypoint sleep "$IMG" 7200 > /dev/null && docker exec "$CTR" sh -c 'mkdir -p /work /tmp/qv && echo /work > /tmp/qv/cwd && : > /tmp/qv/env && command -v timeout' > /dev/null || { echo "container lane blocked (container did not start, or no timeout in $IMG)"; : > "$OUT/steps.tsv"; }
    git archive HEAD | docker cp - "$CTR":/work; echo "container $CTR on $IMG ($(docker image inspect -f '{{index .RepoDigests 0}}' "$IMG" 2>/dev/null)), network internal"
    T0=$(date +%s); i=0; svc=""; while IFS="$(printf '\t')" read -r doc line kind cmd; do i=$((i+1))
      case "$kind" in service) svc="$cmd"; echo "step $i $doc:$line PREREQUISITE (service — start each compose image: as a sibling on $NET, never nested docker): $cmd"; continue;; live-infra) echo "step $i $doc:$line PREREQUISITE (live-infra): $cmd"; continue;; publish) echo "step $i SKIPPED (publishes): $cmd"; continue;; external|destructive) echo "step $i $doc:$line PREREQUISITE ($kind): $cmd"; continue;; esac
      B=300; [ "$kind" = install ] && B=900
      if [ "$kind" = install ]; then [ -n "$NETWORK" ] && docker network connect bridge "$CTR" || { echo "step $i $doc:$line blocked (network not declared): $cmd"; continue; }; fi
      docker exec "$CTR" timeout "$B" sh -c 'cd "$(cat /tmp/qv/cwd)"; . /tmp/qv/env; '"$cmd"'; rc=$?; pwd > /tmp/qv/cwd; export -p > /tmp/qv/env; exit $rc' > "$OUT/step$i.out" 2> "$OUT/step$i.err"; rc=$?
      [ "$kind" = install ] && [ -n "$NETWORK" ] && docker network disconnect bridge "$CTR"
      if [ $rc -ne 0 ] && [ $rc -ne 124 ] && [ -n "$svc" ] && grep -qiE 'ECONNREFUSED|connection refused|could not connect|getaddrinfo|ENOTFOUND' "$OUT/step$i.err"; then echo "step $i $doc:$line blocked (service from '$svc' not started in the lane): $cmd"; break; fi
      case $rc in 0) echo "step $i $doc:$line PASS ($kind): $cmd";; 124) echo "step $i $doc:$line blocked (timeout ${B}s): $cmd";; *) echo "step $i $doc:$line FAIL exit $rc ($kind): $cmd — $(tail -2 "$OUT/step$i.err" | tr '\n' ' ')"; break;; esac
    done < "$OUT/steps.tsv"; echo "elapsed $(( $(date +%s) - T0 ))s"
    docker stop "$CTR" > /dev/null; docker network rm "$NET" > /dev/null; fi; fi
find . -newer "$OUT/stamp" -type f -not -path './.git/*' -not -path './node_modules/*' | head -3; echo "write check done (empty = nothing written)"
