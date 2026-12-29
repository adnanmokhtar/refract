#!/usr/bin/env bash
# semantics-parity-scan.sh: candidates for the same input giving another value on V2 (classes 1, 2, 4 to 8, and the routed 3, 9, 10). Read-only; prints groups of file:line, never a finding.
# Usage: semantics-parity-scan.sh [v2-root] [v1-root] [migration-dir]     Leave v1-root out for solo mode (recorded V1 inventory).
# Env: PI=<pair-inventory.py> LIVE=1. The same names V2, V1 and MIG work as variables too.
# Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2. Bash 3.2. A BLOCKED or NOT-RUN line means nobody looked at that class.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
PI="${PI:-$HERE/../../paired-inventory/scripts/pair-inventory.py}"; V2="${1:-${V2:-.}}"; V1="${2:-${V1:-}}"; MIG="${3:-${MIG:-$V2/ai/migration}}"
abs() { (cd "$(dirname "$1")" 2>/dev/null && printf '%s/%s\n' "$(pwd)" "$(basename "$1")") || printf '%s\n' "$1"; }
PI=$(abs "$PI"); MIG=$(abs "$MIG"); [ -n "$V1" ] && V1=$(abs "$V1"); cd "$V2" || exit 2   # grep from inside V2: rg globs also match the root path given
OUT="$(mktemp -d "${TMPDIR:-/tmp}/semantics-parity.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0; mkdir "$OUT/no-v1"; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2): the class is blocked, never 0 hits"; }
if [ -n "$V1" ]; then SIDE=(--v1="$V1" ${LIVE:+--live-v1}); else SIDE=(--v1-inventory="$MIG/v1-inventory"); echo "solo: V1 greps search an empty dir (blocked, no V1 tree)"; fi
[ -f "$PI" ] || echo "NOT-RUN: every V1/V2 lane (no engine at $PI: pass PI=<path>); the classes that read lane rows are blocked"
python3 -I "$PI" "${SIDE[@]}" --v2=. --lanes=I-MONEY,I-CONF,I-RULES --pair-map="$MIG/pair-map.tsv" --ledger="$MIG/ledger.md" --out="$OUT/run" > "$OUT/candidates.tsv" 2> "$OUT/ledger.txt"; echo "pair-inventory exit $?: 0 ran clean · 1 candidates (not a failure) · 2/3/4 BLOCKED: read $OUT/ledger.txt (its last line prints the reason) before any row"
S1=$(ls -d "$OUT"/run/run.*/v1 2>/dev/null | head -1); V1ROOTS=("${S1:-${V1:-$OUT/no-v1}}"); V2ROOTS=(.)
case "/${V1ROOTS[0]}/" in */fixtures/*|*/test/*|*/tests/*|*/spec/*|*/e2e/*|*/docs/*|*/lang/*|*/vendor/*) echo "BLOCKED: the V1 root path holds an excluded segment, so every V1 grep reads 0 files: copy V1 out or use the snapshot";; esac
X=(-g '!**/{node_modules,vendor,dist,build,coverage,storage,bootstrap/cache,migrations}/**' -g '!**/{test,tests,spec,__tests__,__mocks__,fixtures,e2e}/**'
   -g '!**/*.{spec,test,e2e-spec,test-data,fixture,fixtures,d,stories}.*' -g '!**/{lang,locales,i18n,docs}/**' -g '!**/database/{seeders,factories}/**' -g '!**/*.{md,lock,map,snap,json}')
V1STACK=none; [ -f "${V1ROOTS[0]}/composer.json" ] && V1STACK=laravel; [ -d "${V1ROOTS[0]}/supabase/migrations" ] && V1STACK=supabase; echo "V1 stack: $V1STACK (V1 greps read its files: PHP for laravel, SQL + edge functions for supabase, else N/A: never 0 files silently)"
v1g() { local id="$1" php="$2" sb="$3"; shift 3; case "$V1STACK" in laravel) rg -n --pcre2 "$@" "$php" -g '*.php' "${X[@]}" "${V1ROOTS[@]}"; ck "$id" $?;; supabase) if [ "$sb" = - ]; then echo "$id N/A (V1 stack supabase: no grep for this shape; the lane rows carry it)"; else rg -n -i --pcre2 "$sb" -g '*.{sql,ts,toml}' -g '!**/{node_modules,tests,__tests__}/**' -g '!**/*.{test,spec}.ts' "${V1ROOTS[0]}/supabase"; ck "$id" $?; fi;; *) echo "$id N/A (V1 stack $V1STACK: this grep reads Laravel PHP or Supabase SQL; a Rails, Django or Spring V1 prints N/A)";; esac; }
awk -F'\t' '$1=="CANDIDATE" && ($4 ~ /^area:|^(timezone|locale|currency|per_page)$/ || $5 ~ /^(max|clamp_max)$/)' "$OUT/candidates.tsv" | cut -f2-9
say '0. Engines, runtimes, libraries and process zones on both sides (gates 3 and 7 for every class below).'
rg -n --pcre2 '^\s*DB_CONNECTION=|"php"\s*:\s*"[^"]+"|"(?:pg|mysql2|@mikro-orm/(?:postgresql|mysql)|decimal\.js|big\.js|dayjs|luxon|date-fns-tz|i18next)"\s*:|^\s*(?:ENV\s+)?TZ[=\s]|\b(?:APP_TIMEZONE|TZ)\b\s*(?::|=)' -g '*.{json,yaml,yml,example,php}' -g 'Dockerfile*' -g '!**/{node_modules,vendor}/**' -g '!**/*lock*' "${V1ROOTS[@]}" "${V2ROOTS[@]}"; ck SM0 $?
say '1. Rounding calls: V2 (JS/TS, Python) and V1 (PHP). A cents shape `Math.round(x * 100) / 100` is the negative-half pair.'
rg -n --pcre2 'Math\.round\(|\.toFixed\(|\btoDecimalPlaces\(|\bROUND_(?:HALF_\w+|UP|DOWN|CEIL|FLOOR)\b|\bRoundingMode\.\w+|\bquantize\(|(?<![\w.])round\(' -g '*.{ts,tsx,js,py}' "${X[@]}" "${V2ROOTS[@]}"; ck SM1a $?
v1g SM1b '(?<![\w>:$])round\(|\bnumber_format\(|\bbc(?:add|sub|mul|div|mod|pow)\(|\bPHP_ROUND_\w+|RoundingMode::\w+' '\bround\s*\(|\btrunc\s*\(|::\s*numeric\s*\(\s*\d+\s*,\s*\d+|\.toFixed\(|Math\.round\('
say '2. Order and allocation: V2 rounds an aggregate or splits by a count; V1 rounds per line and sums, or allocates a remainder.'
rg -n --pcre2 '[Rr]ound\w*\(\s*[\w.]*(?:[Ss]ub)?[Tt]otal\w*\s*[*/]|[Rr]ound\w*\([^()\n]*/\s*[\w.]*(?:count|length|parts|n)\b|\.toFixed\([^()\n]*\)\s*\*\s*\w*(?:count|length)\b' -g '*.{ts,tsx,js,py}' "${X[@]}" "${V2ROOTS[@]}"; ck SM2a $?
v1g SM2b '\+=\s*round\(|\bfunction\s+allocate\w*\(|\$remainder\b' '\bround\s*\(\s*[\w.]+\s*\*\s*[\w.]+|\bround\s*\([^;]*\)\s*\*\s*\w+|\bsum\s*\(\s*round\s*\('
say '4. Integer division: V2 floor / round / ceil of a quotient, `| 0`, Python `//`; V1 intdiv, (int) casts, fmod.'
rg -n --pcre2 'Math\.(?:floor|round|ceil)\(\s*[^()\n]*?[\w)]\s*/\s*[\w(]|\bparseInt\([^()\n]*/|[\w)]\s*/\s*[\w.]+\s*\|\s*0\b|\w\s*//\s*\w' -g '*.{ts,tsx,js,py}' "${X[@]}" "${V2ROOTS[@]}"; ck SM4a $?
v1g SM4b '\bintdiv\(|\(int\)\s*\(\s*\$[\w>-]+\s*/|\bfmod\(|\bfloor\(\s*\$[\w>-]+\s*/' '\bdiv\s*\(|::\s*(?:int|integer|bigint)\s*/\s*\w+|\w+\s*/\s*\w+\s*\)?\s*::\s*(?:int|integer|bigint)\b|Math\.(?:floor|trunc)\(\s*[\w.]+\s*/'
say '5. Strings and look-alikes: byte vs character lengths, code-unit slicing, split limits, indexOf truthiness.'
rg -n -U --pcre2 'Buffer\.byteLength\(|\.substring\(\s*0\s*,|\.substr\(|\.split\([^()\n]*,\s*\d+\s*\)|(\w+)\s*=\s*[^;\n]*\.(?:indexOf|findIndex|search)\([^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*(?:\(\s*!\s*\1\s*[)&|]|\1\s*==\s*(?:false|null)\b)' -g '*.{ts,tsx,js}' "${X[@]}" "${V2ROOTS[@]}"; ck SM5a $?
v1g SM5b '\bmb_(?:substr|strlen|str_split|strtolower|strtoupper|strimwidth)\(|(?<!mb_)\b(?:substr|strlen|strtolower|strtoupper|ucfirst)\(|\bexplode\([^()\n]*,[^()\n]*,\s*-?\d+\s*\)|\barray_search\(|\bstrpos\(' '\bsplit_part\s*\(|\b(?:left|right|substr|substring)\s*\(|\.(?:slice|substring|substr)\(|\binitcap\s*\('
say '6. Ordering: V2 paged reads with no orderBy, and findOne ordered by one non-id key (ties); V1 single-key orderBy and latest().'
rg -n -U --pcre2 '\.(?:find|findAndCount|findAll|findMany)\(\s*\w+\s*,(?:(?!\borderBy\b)[^;])*?\b(?:limit|offset|take|skip)\b(?:(?!\borderBy\b)[^;])*?\)\s*;|\.(?:findOne\w*|findFirst\w*)\(\s*\w+\s*,[^;]*?\borderBy\s*:\s*\{\s*(?!id\b|uuid\b)\w+\s*:\s*[\w.\x27"]+\s*,?\s*\}' -g '*.{ts,js}' "${X[@]}" "${V2ROOTS[@]}"; ck SM6a $?
v1g SM6b '(?:->orderBy(?:Desc)?\(\s*\x27\w+\x27\s*\)\s*(?:->(?:first|get|paginate|simplePaginate|take|limit)\(|$)|->(?:latest|oldest)\(\))' '\border\s+by\s+[\w.]+(?:\s+(?:asc|desc))?\s*(?:limit\b|\)|;)'
say '7. Null / empty / missing: V2 branches to `undefined` or spreads a key in only when set; V1 forces lists and nulls.'
rg -n --pcre2 '\?\s*[^:;\n]+:\s*undefined\b|\.\.\.\(\s*[^()\n]*?&&\s*\{|\bjson:"\w+,omitempty"|\bexclude_(?:none|unset)\s*=\s*True' -g '*.{ts,tsx,js,go,py}' "${X[@]}" "${V2ROOTS[@]}"; ck SM7a $?
v1g SM7b '(?:->values\(\))|=>\s*\$this->\w+\?->|\bjson_encode\(|\barray_filter\((?![^\n]*array_values)|JSON_(?:PRESERVE_ZERO_FRACTION|FORCE_OBJECT)' '\bjsonb?_strip_nulls\s*\(|\bnullif\s*\(\s*[\w.]+\s*,\s*\x27\x27\s*\)|\bcoalesce\s*\(\s*[\w.]+\s*,\s*\x27\x27\s*\)'
say '8. Time zones: V2 parses dates with no zone; V1 parses in the app zone (Carbon). The config pair is the I-CONF row above.'
rg -n --pcre2 '\bdayjs\(\s*[\w.]+\s*\)(?!\s*\.tz)|\bmoment\(\s*[\w.]+\s*\)(?!\s*\.tz)|\bnew Date\(\s*\w*(?:Raw|Str|String|query|body|params|input|from|to)\w*\s*\)|\bDate\.parse\(|\bdatetime\.(?:now|fromisoformat|strptime)\((?![^)\n]*tz)' -g '*.{ts,tsx,js,py}' "${X[@]}" "${V2ROOTS[@]}"; ck SM8a $?
v1g SM8b 'Carbon::(?:parse|createFromFormat)\(|\bstrtotime\(|->(?:timezone|setTimezone)\(|\bdate_default_timezone_set\(|->(?:startOfDay|endOfDay|addMonths?|subMonths?)\(' '\bat\s+time\s+zone\b|\bdate_trunc\s*\(|::\s*date\b|\bcurrent_date\b|\btimezone\s*\('
say '3 / 9 / 10. routed: the V1 inventory each owner needs (decimal casts, plural calls, implicit transactions and locks).'
v1g SM-routed '\x27decimal:\d+\x27|\btrans_choice\(|@choice\(|\bDB::transaction\(|->(?:lockForUpdate|sharedLock)\(\)' '::\s*numeric\s*\(|\bfor\s+update\b|\bpg_advisory\w*lock\b|\bisolation\s+level\b'
for R in "$V1" .; do [ -n "$R" ] && find "$R" -newer "$OUT/stamp" -type f -not -path '*/node_modules/*' | head -3; done; echo "write check done (empty = nothing written)"
echo "run folder: $OUT"
