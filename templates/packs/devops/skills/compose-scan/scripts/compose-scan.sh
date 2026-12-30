#!/usr/bin/env bash
# compose-scan.sh [root] : compose files, who loads each one, and the merged model of every set
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# A tool or lane that did not run prints NOT-RUN or blocked with the reason: that is never a clean result.
# Reads only; working files go to $SCAN (or a new folder under $TMPDIR). bash 3.2 and later.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

[ -n "${ZSH_VERSION:-}" ] && setopt shwordsplit nonomatch   # the compose argv below is split on spaces in bash and zsh alike
X=(-g '!**/{node_modules,vendor,dist,build,out,target,.venv,venv,coverage,.next,.turbo,generated}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/{docs,ai,.claude,.git}/**')
CMP=(--sort path --hidden -g '*compose*.{yml,yaml}' "${X[@]}")
INV=(--hidden -g '*.sh' -g '**/Makefile' -g '**/package.json' -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '**/Jenkinsfile*'
     -g '**/*.service' -g '**/{ansible,playbooks,roles}/**/*.{yml,yaml}' -g '**/Procfile' -g '**/justfile' -g '**/Taskfile*.yml' "${X[@]}")
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*#')   # drops comment-only hit lines
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/compose-scan.XXXXXX")}"; echo "SCAN=$SCAN"
echo '# 0a compose files (canonical names auto-load an override; any other name loads only through -f)'
rg --files "${CMP[@]}" . | sort | tee "$SCAN/cf.txt"
echo '# 0b invocations: which files and profiles each one loads (no -f / COMPOSE_FILE = the canonical file + every override in its directory)'
rg -n --pcre2 "${INV[@]}" '\bdocker[ -]compose\b[^\n]*?\s(up|pull|run|create|start|restart|deploy|config)\b|\bdocker\s+stack\s+deploy\b|\bCOMPOSE_(FILE|PROFILES)\s*[=:]' . | "${NC[@]}" | sort > "$SCAN/inv.txt"
awk '{ f = ($0 ~ /[ \t](-f|--file)[ =]|COMPOSE_FILE/) ? "files=explicit" : "files=DEFAULT(+override)"; p = ($0 ~ /--profile|COMPOSE_PROFILES/) ? "profiles=set" : "profiles=none"
       w = ($0 ~ /--wait/) ? "wait=yes" : "wait=no"; print f, p, w, "::", $0 }' "$SCAN/inv.txt"
echo '# 0c override files (each auto-merges into a DEFAULT invocation run in its directory; measured: any override name pairs with any base name)'
rg -N --pcre2 '(^|/)(docker-)?compose\.override\.ya?ml$' "$SCAN/cf.txt"
echo '# 0d compose engine: plugin, else the CLI image over the daemon, else static only'
DCI="docker:29.5.2-cli@sha256:9ba8e32bfc35a2c7ae2feb1e3241b2778ae21dee80f4dcd31d04e1cfdea86ea2"
if docker compose version >/dev/null 2>&1; then DC="docker compose"; elif docker image inspect "$DCI" >/dev/null 2>&1; then DC="docker run --pull=never --rm -v ${PWD}:${PWD}:ro -w ${PWD} $DCI docker compose"
else DC=""; echo "model lane: NOT-RUN (no compose plugin, and the CLI image is not local — to enable: docker pull $DCI): static greps only, every row [report-flagged]"; fi
[ -n "$DC" ] && echo "model lane: $($DC version --short 2>&1 | head -1) via ${DC%% compose*}"
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$SCAN" && cat > model.jq <<'JQ'
def oneshot($n; $v): ($n + " " + ([$v.command // [] | if type == "array" then .[] else . end] | join(" "))) | test("migrat|seed|(^|[^a-z])init([^a-z]|$)|setup|bootstrap|alembic|flyway|liquibase"; "i");
def stateful: test("(^|/)(postgres|postgis|mysql|mariadb|mongo|redis|valkey|keydb|rabbitmq|elasticsearch|opensearch|minio|clickhouse|cassandra|neo4j|influxdb|meilisearch|qdrant|kafka|zookeeper)([:@]|$)"; "i");
def reps($v): ($v.deploy.replicas // $v.scale // 1);
.services as $S | $S | to_entries[] | .key as $s | .value as $v |
( ($v.depends_on // {}) | to_entries[] | .key as $t | .value.condition as $c | $S[$t] as $tv |
  if $tv == null then "1 DEP-UNDEFINED \($s) -> \($t) (a profile or another file: read config --profiles)"
  elif $c == "service_started" and oneshot($t; $tv) then "1 DEP-ONESHOT-STARTED \($s) -> \($t) (a one-shot: service_completed_successfully)"
  elif $c == "service_started" then "1 DEP-STARTED \($s) -> \($t) target-healthcheck=\(if $tv.healthcheck == null then "none" elif $tv.healthcheck.disable then "disabled" else "yes" end)"
  elif $c == "service_healthy" and $tv.healthcheck == null then "1 DEP-HEALTHY-NO-HC \($s) -> \($t) (up fails unless the image has a HEALTHCHECK)"
  elif $c == "service_healthy" and $tv.healthcheck.disable == true then "1 DEP-HEALTHY-HC-DISABLED \($s) -> \($t) (up fails: no healthcheck)"
  else empty end ),
( ($v.healthcheck.test // null) as $x | if $x == null then empty
  elif ($x | type) == "array" and $x[0] == "CMD" and (($x[1] // "") | test(" ")) then "2 HC-CMD-ONE-STRING \($s): \($x | tojson) (exec of one argv word: never healthy)"
  else ((if ($x | type) == "array" then (if $x[0] == "CMD" then $x[1] elif $x[0] == "CMD-SHELL" then ($x[1] | split(" ")[0]) else "" end) else ($x | split(" ")[0]) end) as $b
    | if $b == "curl" or $b == "wget" then "2 HC-BINARY \($s): \($b) in \($v.image // "build:")" else empty end) end ),
( if ($v.restart // "" | test("always|unless-stopped")) and oneshot($s; $v) then "7 RESTART-ONESHOT \($s): restart=\($v.restart) re-runs it forever"
  elif $v.restart == null and $v.deploy.restart_policy == null and ($v.profiles // []) == [] and (oneshot($s; $v) | not) then "7 RESTART-NONE \($s)" else empty end ),
( $v.stop_grace_period // empty | select(test("^[0-9]+s$") and (rtrimstr("s") | tonumber) < 10) | "7 GRACE-SHORT \($s): stop_grace_period=\(.) (default 10s): compare the app drain (deploy-safety-scan §5)" ),
( if $v.container_name and reps($v) > 1 then "6 CN-SCALED \($s): container_name with replicas=\(reps($v))" elif $v.container_name then "6 CN \($s)" else empty end ),
( if reps($v) > 1 and ([$v.ports[]? | objects | select((.published // "") | test("^[0-9]+$"))] | length) > 0 then "6 PORT-SCALED \($s): fixed host port with replicas=\(reps($v))" else empty end ),
( $v.image // empty | if test("\\$\\{[A-Za-z_][A-Za-z0-9_]*\\}") then "3 IMAGE-VAR-NODEFAULT \($s): \(.)" elif test("\\$|@sha256:") then empty
  elif test(":latest$") then "5 IMAGE-LATEST \($s): \(.)" elif (test(":[^/]+$") | not) then "5 IMAGE-UNTAGGED \($s): \(.)" else empty end ),
( if ($v.image // "" | stateful) and ([$v.volumes[]? | select(.type == "volume" and .source != null or .type == "bind")] | length) == 0 then "6 STATEFUL-ANON \($s): \($v.image) keeps its data in an anonymous volume (down + up loses it)" else empty end ),
( $v.volumes[]? | select(.type == "bind" and (.target | test("^/(app|code|src|usr/src/app|srv/app|var/www/html|home/node/app)(/src)?/?$"))) | "4 BIND-CODE \($s): \(.source) -> \(.target) (source tree over the image's code)" ),
( if $v.profiles then "4 PROFILE \($s): \($v.profiles | join(","))" else empty end ),
( $v.env_file[]? | "3 ENV-FILE \($s): \(.path) required=\(.required // true)" ),
( if $v.links then "6 LINKS \($s): \($v.links | join(","))" else empty end )
JQ
) || echo "NOT-RUN: could not write model.jq into $SCAN: its rows below are missing, not clean"
SETS="$SCAN/sets.txt"; : > "$SETS"
rg -N --pcre2 '(^|/)(compose|docker-compose)\.ya?ml$' "$SCAN/cf.txt" | while IFS= read -r f; do d=$(dirname "$f"); grep -qx "D $d" "$SETS" || echo "D $d" >> "$SETS"; done
rg -o --pcre2 '(\s(-f|--file)[ =]\S+)+' -r '$0' "$SCAN/inv.txt" | sed -E 's/^[^:]+:[0-9]+://; s/--file[ =]/-f /g; s/["\x27]//g' | sort -u | sed 's/^ */F /' >> "$SETS"
echo '# 1-7 model rows per file set (D = a DEFAULT invocation in that directory; F = an -f set an invocation names); § number first'
if [ -n "$DC" ]; then while read -r k a; do
  if [ "$k" = D ]; then o="--project-directory $a"; else o="$a"; fi
  if [ "$k" = F ]; then h="invocations: $(grep -cF -e "$a" "$SCAN/inv.txt"), with --profile: $(rg -F -- "$a" "$SCAN/inv.txt" | grep -cE -e "--profile|COMPOSE_PROFILES")"; else h="DEFAULT invocations: 0b rows whose working dir is $a"; fi
  echo "## set $k $a ($h)"; $DC $o config --no-interpolate --format json > "$SCAN/m.json" 2> "$SCAN/m.err" || { echo "NOT-RUN $(head -c 200 "$SCAN/m.err")"; continue; }
  jq -r -f "$SCAN/model.jq" "$SCAN/m.json" | awk '/ RESTART-NONE / { r = r " " $3; next } { print } END { if (r != "") print "7 RESTART-NONE (a finding only on a host-deployed set):" r }'
  $DC $o config -q 2>&1 | rg -o --pcre2 'The "\w+" variable is not set|attribute `version` is obsolete|env file \S+ not found|required variable \w+ is missing|Found multiple config files' | sort | uniq -c | sed 's/^/  config: /'
  $DC $o config --variables 2>/dev/null | awk 'NR > 1 && $2 == "false" && NF == 2 { print "3 VAR-NODEFAULT " $1 }'
  if [ "$k" = D ] && ls "$a"/*compose.override.y*ml >/dev/null 2>&1; then b=$(ls "$a"/compose.y*ml "$a"/docker-compose.y*ml 2>/dev/null | head -1)
    $DC -f "$b" config --no-interpolate --format json > "$SCAN/b.json" 2>/dev/null && jq -r --slurpfile B "$SCAN/b.json" '.services | to_entries[] | .key as $s | ($B[0].services[$s] // null) as $o |
      if $o == null then "4 OVERRIDE-ADDS service \($s)" else ((.value.ports // []) - ($o.ports // []) | .[] | "4 OVERRIDE-ADDS port \($s): \(tojson)"), ((.value.volumes // []) - ($o.volumes // []) | .[] | "4 OVERRIDE-ADDS volume \($s): \(.source) -> \(.target)"),
        (if .value.command != $o.command then "4 OVERRIDE-ADDS command \($s): \(.value.command | tojson)" else empty end) end' "$SCAN/m.json"; fi
done < "$SETS"; fi
echo '# 1-7 static lane (raw files: line numbers for the model rows; the only lane when the model lane is blocked)'
rg -n -A3 --pcre2 "${CMP[@]}" '^\s*depends_on:\s*(\[|$)|^\s*condition:\s*service_started\b' . | "${NC[@]}"
rg -n --pcre2 "${CMP[@]}" '^\s*test:\s*\[\s*["\x27]CMD["\x27]\s*,\s*["\x27][^"\x27]*\s[^"\x27]*["\x27]|^\s*test:[^\n]*\b(curl|wget)\b|^\s*disable:\s*true' . | "${NC[@]}"
rg -n --pcre2 "${CMP[@]}" '(?<!\$)\$\{[A-Za-z_]\w*\}|(?<![\$\w])\$[A-Za-z_]\w*' . | "${NC[@]}"
rg -n --pcre2 "${CMP[@]}" '^\s*image:\s*["\x27]?(?![^\n]*\$)(?![^\n]*@sha256:)([\w.-]+/)*[\w.-]+(:latest)?["\x27]?\s*$' . | "${NC[@]}"
rg -n --pcre2 "${CMP[@]}" '^version:|^\s*links:|^\s*container_name:|^\s*replicas:\s*([2-9]|\d{2,})|!reset|!override' . | "${NC[@]}"
rg -n --pcre2 "${CMP[@]}" '^\s*restart:\s*["\x27]?(always|unless-stopped)|^\s*stop_grace_period:|^\s*init:\s*true|^\s*profiles:' . | "${NC[@]}"
echo '# R routed to security iac-scan §2 when installed (published ports without 127.0.0.1, literal passwords, host privilege, docker.sock): listed, never posted here'
rg -n --pcre2 "${CMP[@]}" '^\s*-\s*[\x22\x27]?(?!127\.0\.0\.1:|localhost:|\[::1\]:)[\d.\[\]:]*\d+:\d+|^\s*published:\s*[\x22\x27]?\d' . | "${NC[@]}"
rg -n --pcre2 -i "${CMP[@]}" '\w*(PASSWORD|_PASS|_PWD)\w*[\x22\x27]?\s*[:=]\s*[\x22\x27]?(?!\$\{)[^\s\x22\x27]+|ALLOW_EMPTY_PASSWORD|HOST_AUTH_METHOD[\x22\x27]?\s*[:=]\s*[\x22\x27]?trust' . | "${NC[@]}"
rg -n --pcre2 "${CMP[@]}" '^\s*(privileged:\s*true|network_mode:\s*[\x22\x27]?host|pid:\s*[\x22\x27]?host|cap_add:)|/var/run/docker\.sock|/run/docker\.sock' . | "${NC[@]}"
