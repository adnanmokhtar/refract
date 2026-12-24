#!/usr/bin/env bash
# fix-diff-check.sh — reads a backend fix's own diff for a loosened contract, a removed check and a changed public surface, for /backend-fix (read-only)
# Usage: bash fix-diff-check.sh <base commit> [oracle test file ...]     run from the repository root
# Output: LOOSER, REMOVED, SURFACE, FILE lines (each must be explained or reverted), HARNESS lines for the tests named.
# Exit:   0 nothing printed · 1 lines to explain · 3 NOT-RUN.  bash 3.2, ripgrep with PCRE2.
FIX_BASE="${1:-}"; [ $# -gt 0 ] && shift
command -v rg >/dev/null 2>&1 && rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep with PCRE2 is absent. Read the diff by hand.'; exit 3; }
git rev-parse --verify --quiet "$FIX_BASE^{commit}" >/dev/null || { echo "NOT-RUN: no such base commit: $FIX_BASE"; exit 3; }
N=0
P() { local o; o=$(cat); [ -n "$o" ] || return 0; printf '%s\n' "$o" | sed "s/^/$1 /"; return 1; }
git diff --no-ext-diff -U0 "$FIX_BASE" | rg -n --pcre2 '^\+(?!\+\+).*(?:\b(?:whitelist|forbidNonWhitelisted|forbidUnknownValues|transform)\s*:\s*false\b|\benableImplicitConversion\s*:\s*true\b|@(?:IsOptional|Allow)\s*\(|\bskip(?:Missing|Null|Undefined)Properties\b|\bValidateIf\s*\(\s*\(\)\s*=>\s*false|@HttpCode\s*\(|\bHttpStatus\.(?:OK|BAD_REQUEST)\b|\.(?:status|code)\s*\(\s*(?:200|400)\s*\)|\bstatus_code\s*=\s*(?:200|400)\b|\bcatch\s*(?:\(\s*\w*\s*(?::\s*\w+)?\s*\))?\s*\{\s*(?:return|reply)\b|\breturn\s+\{\s*(?:ok|success)\s*:\s*true\b|@ts-(?:ignore|expect-error)|\bas\s+any\b|\bskipLibCheck\b|eslint-disable|--exclude-path-regex|--max-examples|--checks\s+(?!all\b)|\b(?:attempts|retries)\s*:|\bremoveOnFail\s*:\s*true|\bignore_invalid_triggers\s*=\s*True|\bwhiny_transitions\s*:\s*false|\ballow_event_without_transition\s*=\s*True)' | P LOOSER || N=1
git diff --no-ext-diff -U0 "$FIX_BASE" | rg -n --pcre2 '^-(?!--).*(?:\b(?:it|test|describe)(?:\.\w+)?\s*\(|\bexpect\s*\(|\bassert\w*\b|--fail-on\b|@(?:ValidateNested|Type|IsNotEmpty|IsDefined|Max|ArrayMaxSize)\b|\binstanceof\s+\w+|\bgetStatus\s*\()' | P REMOVED || N=1
git diff --no-ext-diff -U0 "$FIX_BASE" | rg -n --pcre2 '^[+-](?![+-]{2}).*(?:@HttpCode|@Api(?:Response|Property\w*)\b|@(?:Expose|Exclude|Transform)\b|\bHttpStatus\.\w+|\bDecimal\b|\bbigint\b|\bBigInt\b|\btoFixed\s*\(|\bCOERCE_DECIMAL_TO_STRING\b|\bforbidNonWhitelisted\b|\bAPP_(?:PIPE|FILTER|INTERCEPTOR)\b|\buseGlobal(?:Pipes|Filters|Interceptors)\b|@(?:Cron|Interval|Processor)\b|\btimeZone\b|\bqueue\.add\s*\()' | P SURFACE || N=1
git diff --no-ext-diff --name-status "$FIX_BASE" | rg -n --pcre2 '^D\s|(?:openapi|swagger)[^/]*\.(?:json|ya?ml)$|\.github/workflows/|\.gitlab-ci|(?:^|/)(?:main|configure-app|app\.module)\.ts$' | P FILE || N=1
for F in "$@"; do
  rg -n --pcre2 '\bnew\s+\w*ValidationPipe\s*\(|\bnew\s+(?:Fastify|Express)Adapter\s*\(\s*\)|\bFastify\s*\(|\bexpress\s*\(\s*\)|\buseGlobal(?:Pipes|Filters)\s*\(' "$F" | P "HARNESS builds its own app, not the one that ships: $F" || N=1
  n=$(rg -c --pcre2 '\bAppModule\b|\b(?:configure|setup|create)App\w*\s*\(|\bcreate_app\s*\(|@SpringBootTest\b|DJANGO_SETTINGS_MODULE|\bTestClient\s*\(\s*app\b' "$F"); [ "${n:-0}" -ge 1 ] || { echo "HARNESS does not import the app factory: $F"; N=1; }
  rg -n --pcre2 '\bsqlite3?\b|:memory:|\bpg-mem\b' "$F" | P "HARNESS a stand-in database: $F" || N=1
done
exit $N
