#!/usr/bin/env bash
# api-consistency-probes.sh — path, timeout and retry probes for api-consistency-audit (read-only)
# Usage: bash api-consistency-probes.sh [--routes=<file: METHOD /path  file:line per line>] [root ...]     default root: .
# Output: P<n> path probes (need --routes), T timeout sites and values, R retry sites and callers with none. A hit is a candidate.
# Exit:   0 ran · 1 a search failed · 3 NOT-RUN.  bash 3.2, ripgrep.
ROUTES=''; ROOTS=()
for a in "$@"; do case "$a" in --routes=*) ROUTES="${a#--routes=}" ;; *) ROOTS+=("$a") ;; esac; done
[ "${#ROOTS[@]}" -gt 0 ] || ROOTS=(.)
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Read the clients and routes by hand.'; exit 3; }
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
O="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/api-consistency.XXXXXX")}"; mkdir -p "$O"; : > "$O/err"
if [ -n "$ROUTES" ] && [ -s "$ROUTES" ]; then
  # parameters become {id}; /api and /vN are dropped; only `/:param` is a parameter, so `{id}:verb` stays whole
  awk '{print $2}' "$ROUTES" | sed -E 's/\{[^}]*\}/{id}/g; s#/:[A-Za-z_][A-Za-z0-9_]*#/{id}#g; s#^/(api/)?(v[0-9]+/)?#/#' | sort -u > "$O/paths.txt"
  # the verb is a whole segment or is followed by a separator or a capital: /addresses is not "add"
  grep -nE '/(get|list|create|new|add|update|edit|set|delete|remove|destroy|cancel|send|fetch|do|run|process|handle|perform)((-|_|[A-Z])[A-Za-z0-9_-]*)?(/|$)' "$O/paths.txt" | sed 's/^/P1 verb in a path: /'
  grep -oE '(^|/)[A-Za-z][A-Za-z0-9_-]*' "$O/paths.txt" | tr -d '/' | sort -u > "$O/segments.txt"
  awk '/_/{s++;next} /[A-Z]/{c++;next} /-/{k++;next} {p++} END{print "P2 segment styles: kebab",k+0,"· single word",p+0,"· snake",s+0,"· camel or Pascal",c+0}' "$O/segments.txt"
  grep -vE '^[a-z][a-z0-9-]*$' "$O/segments.txt" | sed 's/^/P2 not kebab-case: /'
  awk -F/ '{n=0; for(i=1;i<=NF;i++) if($i!="" && $i!="{id}") n++; if(n>4) print "P3 nested " n " levels: "$0}' "$O/paths.txt"
  awk -F/ '{split("",seen); for(i=1;i<=NF;i++) if($i!="" && $i!="{id}"){ if($i in seen){print "P4 repeated segment: "$0; break} seen[$i]=1 }}' "$O/paths.txt"
  grep -nE '//|.+/$' "$O/paths.txt" | sed 's/^/P5 empty or trailing segment: /'
else echo 'P NOT-RUN: no --routes file. Write one line per route: METHOD /path  file:line'; fi
X=(-g '!**/*.{spec,test}.*' -g '!**/{test,tests,__tests__,__mocks__,node_modules,dist,build,vendor,venv,.venv}/**')
rg -n --no-heading -e '\btimeout\s*[:=]\s*[0-9_]+' -e '\b(timeoutMs|requestTimeout|connectTimeout|readTimeout|socketTimeout|deadline)\s*[:=]' \
  -e 'AbortSignal\.timeout\(\s*[0-9_]+' -e 'WithTimeout\(\s*[a-z]+,\s*[0-9]+' "${X[@]}" "${ROOTS[@]}" 2>> "$O/err" | sort -t: -k1,1 > "$O/timeouts.txt"
sed 's/^/T site: /' "$O/timeouts.txt"
sed -E 's/^[^:]+:[0-9]+://' "$O/timeouts.txt" | grep -oE '([Tt]imeout[A-Za-z]*|deadline)[[:space:]]*([:=]|\()[[:space:]]*([a-z]+,[[:space:]]*)?[0-9_]+' \
  | grep -oE '[0-9_]+$' | tr -d '_' | sort -n | uniq -c | sort -rn | sed 's/^/T value (count, number; the unit is the library'"'"'s): /'
rg -n --no-heading -e '\b(retries|maxRetries|max_attempts|maxAttempts|retryCount|attempts)\s*[:=]\s*[0-9]+' -e '\b(backoff|retryDelay|retry_backoff|initialInterval)\s*[:=]' \
  -e '\b(retry|Retry|with_retry|@Retryable|retryWhen|p-retry|tenacity|backoff\.on_exception)\b' "${X[@]}" "${ROOTS[@]}" 2>> "$O/err" > "$O/retries.txt"
sed 's/^/R site: /' "$O/retries.txt"
rg -l -e "(from|require\()\s*['\"](axios|undici|got|node-fetch|ky|ofetch|@nestjs/axios)['\"]" -e '\bfetch\(' -e '\bHttpService\b' -e '\bHttpClient\b' \
  -e '^\s*(import|from)\s+(requests|httpx|aiohttp|urllib3)\b' -e '"net/http"' -e '@grpc/grpc-js|grpc\.(insecure_channel|Dial)' \
  "${X[@]}" "${ROOTS[@]}" 2>> "$O/err" | sort > "$O/callers.txt"
awk -F: '{print $1}' "$O/retries.txt" | sort -u > "$O/has-retry.txt"
comm -23 "$O/callers.txt" "$O/has-retry.txt" | sed 's/^/R outbound caller with no retry setting: /'
if [ -s "$O/err" ]; then echo 'NOT-RUN: a search failed:'; head -5 "$O/err"; exit 1; fi
exit 0
