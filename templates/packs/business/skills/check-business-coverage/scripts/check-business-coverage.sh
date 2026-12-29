#!/usr/bin/env bash
# check-business-coverage.sh: forward routes with no inverse, API-only inverses, sends with no resend, unsubscribe headers, erasure and export routes, dead ends.
# Usage: OUT=<run folder outside the repo> bash check-business-coverage.sh [server-root ...] [--web=client-root ...]
#   Run from the repo root. Roots hold the server code (default: .), one argument each.
#   Manifests, migrations and CI files are always searched from the repo root.
# Output: "## <group>" then its hits, path:line:text. Group N feeds class N of SKILL.md. A hit is a candidate, not a finding.
# Exit: 0 every group ran; 2 a root is missing or a group is BLOCKED; 3 NOT-RUN (rg with PCRE2 is absent).
set -u
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
ROOTS=(); WEB=()
for a in "$@"; do case "$a" in --web=*) WEB+=("${a#--web=}") ;; *) ROOTS+=("$a") ;; esac; done
[ ${#ROOTS[@]} -gt 0 ] || ROOTS=(.)
[ ${#WEB[@]} -gt 0 ] || WEB=(.)
for r in "${ROOTS[@]}" "${WEB[@]}"; do [ -e "$r" ] || { echo "BLOCKED: no such root: $r (nothing was searched)"; exit 2; }; done
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: rg with PCRE2 is absent. No class was searched: read the files by hand."; exit 3; }
OUT="${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/cycles.XXXXXX")}"; mkdir -p "$OUT/none"; BLOCKED=0; echo "run folder: $OUT"
HERE="$(cd "$(dirname "$0")" && pwd)"
h() { printf '## %s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { BLOCKED=$((BLOCKED + 1)); echo "$1 BLOCKED (rg exit $2): this group was not searched, never 0 hits"; }; }
SM="$HERE/../../feature-surface-scan/scripts/surface-map.py"; [ -f "$SM" ] || SM=.claude/skills/feature-surface-scan/scripts/surface-map.py          # product pack
DT="$HERE/../../validation-boundary-scan/scripts/dto-types.py"; [ -f "$DT" ] || DT=.claude/skills/validation-boundary-scan/scripts/dto-types.py   # backend pack
CODE=(-g '*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,py,rb,php,java,kt,go,cs,vue,svelte}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,seeds,seeders}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/*.test-data.*' -g '!**/*.fixture*.*' -g '!**/test_*.py' -g '!**/*_test.go'
   -g '!**/{migrations,migration,db/migrate}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.min.*')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')
# 0a the route table: surface-map (multi-framework) → dto-types (Nest) → greps (0c, hand-paired)
if command -v python3 >/dev/null 2>&1 && [ -f "$SM" ]; then python3 -I -B "$SM" . --inventory --classes=2 > "$OUT/sm.tsv" 2> "$OUT/sm.err"; echo "0a surface-map exit $?"
  awk -F'\t' '/^# ROUTE/{f=1;next} /^# /{f=0} f{print $2"\t"$4"\t"$5}' "$OUT/sm.tsv" > "$OUT/routes.tsv"
elif command -v python3 >/dev/null 2>&1 && [ -f "$DT" ]; then python3 -I -B "$DT" --routes > "$OUT/dt.tsv" 2>/dev/null; echo "0a dto-types --routes exit $? (Nest only; read its columns into routes.tsv)"; : > "$OUT/routes.tsv"
else echo '0a NOT-RUN (no route inventory script): grep 0c lists the decorators; §1–§2 are paired by hand per controller'; : > "$OUT/routes.tsv"; fi
h 0a; wc -l < "$OUT/routes.tsv"
# 0b the pairing: every POST that creates on a CRUD collection or names a forward verb, and the inverse looked for under the same resource
python3 -I "$HERE/pair-routes.py" "$OUT/routes.tsv" > "$OUT/pairs.txt"
echo "0b pairing exit $?"; cat "$OUT/pairs.txt"
# 0c the hand lane: route decorators and calls per framework (also the cross-check of 0a's count)
h 0c; rg -n --pcre2 '@(Post|Delete|Put|Patch)\(|@(Post|Delete|Put|Patch)Mapping\(|\b(router|app|fastify|server|r)\.(post|delete|put|patch)\(\s*["\x27`]|@\w+\.(post|delete|put|patch)\(\s*["\x27]|\bRoute::(post|delete|put|patch|resource|apiResource)\(|^\s*resources?\s+:\w+|\.(POST|DELETE|PUT|PATCH)\(\s*"/|\[Http(Post|Delete|Put|Patch)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | wc -l; ck 0c ${PIPESTATUS[0]}
h 0d; rg -l --pcre2 '\b(cycles?|forward|inverse|counterparts?)\b' -g 'ai/business-flows.md' -g 'ai/users-and-personas.md' -g '!**/node_modules/**' .; ck 0d $?
# 2 CY-2 inverse routes in the API (2a) and, per inverse path, a reference in the client roots (2b: none = API-only)
grep -iE $'^(DELETE\t|POST\t[^\t]*/(cancel|revoke|unsubscribe|disable|disconnect|deactivate|remove|unlink|leave|archive|close)\\b)' "$OUT/routes.tsv" > "$OUT/inverse.tsv"; h 2a; wc -l < "$OUT/inverse.tsv"
h 2b; while IFS="$(printf '\t')" read -r m p s; do seg=$(printf '%s' "$p" | tr '/' '\n' | grep -v '^[:{<*[]' | grep -v '^$' | tail -2 | paste -sd'\t' -); [ -n "$seg" ] || continue; a=${seg%%$(printf '\t')*}; b=${seg##*$(printf '\t')}; pat="$a"; [ "$a" = "$b" ] || pat="$a/[^\"'\x60\\s]{0,80}$b"; rg -q --pcre2 "$pat" "${CODE[@]}" "${X[@]}" "${WEB[@]}" 2>/dev/null || printf '%s %s\t%s\tno client reference to %s\n' "$m" "$p" "$s" "$pat"; done < "$OUT/inverse.tsv" > "$OUT/apionly.txt"; cat "$OUT/apionly.txt"
# 3 CY-3 sends (3a) vs resends (3b); user-started async work (3c) — is there a status route or screen?
h 3a; rg -n --pcre2 '(?i)\b(send|email|mail|deliver)\w*(invite|invitation|verification|verify|otp|code|magic_?link|reset|confirmation|receipt|activation)\w*\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 3a ${PIPESTATUS[0]}
h 3b; rg -n --pcre2 '(?i)\bre_?send\w*' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | wc -l; ck 3b ${PIPESTATUS[0]}
h 3c; rg -n --pcre2 '(?i)\b(queue|\w+Queue)\.add\(\s*["\x27]\w*(export|import|report|bulk|sync|generate|upload)\w*|\b(enqueue|dispatch|apply_async|perform_later|delay)\w*\([^)\n]*(export|import|report|bulk)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 3c ${PIPESTATUS[0]}
# 4 CY-4 marketing senders (4a: files that send mail and name marketing) and the RFC 8058 header pair (4b)
rg -l --pcre2 '(?i)\b(newsletter|marketing|campaign|promotional|drip|broadcast)\w*|\b\w*digest_?(e?mail|send)\w*|\bweekly_?digest\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$OUT/mkt.txt"; ck 4 $?
F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/mkt.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none")
h 4a; rg -l --pcre2 '(?i)\b(sendMail|sendEmail|send_mail|send_mass_mail|mailer|transporter\.send|ses\.send\w*|sgMail|resend\.emails|postmark|mailgun|nodemailer|ActionMailer|Mailable|EmailMessage)\b' "${F[@]}"; ck 4a $?
h 4b; rg -n --pcre2 '(?i)List-Unsubscribe(-Post)?|List-Unsubscribe=One-Click|\bunsubscribe_?(url|link|token)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 4b ${PIPESTATUS[0]}
# 5 CY-5 web account deletion and data export routes and handlers (server and client)
h 5; rg -n --pcre2 '(?i)["\x27/](delete|erase|close|deactivate)[-_/]?(my[-_]?)?(account|me|user|profile|data)\b|\bgdpr\w*|\bdata[-_]?export\b|\bexport[-_]?(my[-_]?)?(data|account)\b|\bdownload[-_]?my[-_]?data\b|\btakeout\b|\bportability\b|\bright[-_]?to[-_]?(erasure|be[-_]?forgotten)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" "${WEB[@]}" | "${NC[@]}"; ck 5 ${PIPESTATUS[0]}
# 6 CY-6 dead ends — expired / invalid / used tokens, links and codes (is there a request-new path?) and declined payments
h 6; rg -n --pcre2 '(?i)\b(expired|invalid|used|declined|insufficient)\w*[^\n]{0,40}\b(token|link|code|invite|otp|reset|card|payment)\w*' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | wc -l; ck 6 ${PIPESTATUS[0]}
if [ "$BLOCKED" -gt 0 ]; then echo "done: $BLOCKED group(s) BLOCKED"; exit 2; fi
echo "done: every group ran"
