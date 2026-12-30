#!/usr/bin/env bash
# n-plus-one-scan.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: n-plus-one-scan.sh [root]      root defaults to the current folder; paths print relative to it
#   MAX=60   lines shown per group (0 = all); the full list of a longer group stays in the file it names
# Output: one "== <group>: <count>" line per group, its hits under it, "note:" for what a lane could not read.
# Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: ${1:-.}"; exit 2; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN (rg not installed): search by hand with the words on the page'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN (this rg has no PCRE2): search by hand with the words on the page'; exit 3; }
MAX="${MAX:-60}"; RC=0; G=""; GN=0
RUN="$(mktemp -d "${TMPDIR:-/tmp}/n-plus-one-scan.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
exec 3>&1 4>&2
g() {   # close the open group (count, hits, notes), then open the one named
  exec 1>&3 2>&4
  if [ -n "$G" ]; then
    n=$(grep -c '' "$RUN/g$GN"); echo "== $G: $n"
    if [ "$MAX" -gt 0 ] && [ "$n" -gt "$MAX" ]; then head -n "$MAX" "$RUN/g$GN" | cut -c1-300; echo "   ... $((n - MAX)) more in $RUN/g$GN"
    elif [ "$MAX" -gt 0 ]; then cut -c1-300 "$RUN/g$GN"; else cat "$RUN/g$GN"; fi
    if grep -q '^NOT-RUN' "$RUN/g$GN"; then RC=3; fi
    if grep -v 'No files were searched' "$RUN/e" | grep -qiE '^(rg|xargs|fatal|python3?|Traceback|.*(command not found|Error)):?'; then echo "   NOT-RUN in part: $(grep -v 'No files were searched' "$RUN/e" | head -n 3 | tr '\n' ' ' | cut -c1-300)"; RC=3
    elif grep -q 'No files were searched' "$RUN/e"; then echo '   note: no file of this lane in the tree'
    elif [ -s "$RUN/e" ]; then sed 's/^ */   note: /' "$RUN/e" | head -n 5; fi
  fi
  G="$1"; GN=$((GN + 1)); if [ -n "$G" ]; then exec 1>"$RUN/g$GN" 2>"$RUN/e"; fi
}

X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**'
   -g '!**/.venv/**' -g '!**/*.min.*' -g '!**/*.{md,lock,map,svg,json,snap,sql,yml,yaml}')
# Never a production request path: tests, mocks, fixtures, seeds, migrations, generated ORM clients, MikroORM temp/, i18n, docs, ai/.
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,migrations,migrate,locales,i18n,generated,__generated__,.prisma,temp}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,doc}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!ai/**' -g '!docs/**')
# A loop header, any stack; capture 1 = its indentation (possessive, so it cannot shrink and swallow the file).
L='^([ \t]*+)(?:(?:async\s+)?(?:for|foreach|while)\b|@foreach\b|[^\n]*?(?:\.(?:forEach|map|flatMap|reduce|each\w*|find_each|filter_map|collect|Select|ForEach)\s*(?:\(\s*async\b|\(\s*\w+\s*->|\{\s*(?:\|\w|\w+\s*->)|\s+do\s*\||\(\s*(?:function|fn)\b)|\bEnum\.\w+\([^\n]*\bfn\b))[^\n]*\n'
# The body: up to 30 lines indented deeper than the header (atomic, so blank lines cannot backtrack exponentially);
# comment lines are skipped; \K makes rg print only the hit line. One line is reported per loop: read the whole loop.
B='(?>\1[ \t]+[^\n]*\n|\1\{[ \t]*\n|[ \t]*\n){0,30}?\1[ \t]++(?!//|#|\*|/\*)[^\n]*?\K'
# An awaited call chain; a receiver that is a queue, cache, Redis or object store is never the database (NR).
NR='(?!(?:this\.)?(?:\w*(?:[Rr]edis|[Cc]ache|[Qq]ueue)s?|media|fileStores?|storage|bucket|s3|objectStore|blobs?)\b)'
A='\bawait\s+'"$NR"'(?:[\w$]+(?:\([^()\n]*\))?[!?]?\.)*'
DB='\b(?:db|DB|tx|Tx|repo|conn|pool|store)\b(?:\.\w+(?:\([^()\n]*\))?)*\.'
JR='\b\w*(?:[Rr]epository|Repo|Dao|DAO|entityManager|jdbcTemplate|session)\.'
RA="$A"'(?:find\w*|get\w*By\w*|fetch[A-Z]\w*|load\w*|init|populate|matching|query\w*|execute\w*|raw|getOne\w*|getMany\w*|getRaw\w*|\$queryRaw\w*|(?:Find|First\w*|Single\w*|ToList|ToArray|Load)Async)\b\s*[(<]'
WA="$A"'(?:save\w*|persistAndFlush|flush|insert\w*|update\w*|upsert\w*|create\w*|delete\w*|remove(?!Objects?\b)\w*|destroy|increment|decrement|native(?:Insert|Update|Delete)|(?:SaveChanges|Add\w*|Update\w*|Remove\w*)Async)\b\s*[(<]'
CA="$A"'(?:count\w*|exists?\w*|aggregate\w*|loadCount|getCount|(?:Count|LongCount|Any|All|Sum|Max|Min|Average)Async)\b\s*[(<]'
RO='\.objects\.(?:get|filter|exclude|first|last|all|raw|in_bulk|values\w*)\(|\bsession\.(?:get|query|execute|scalars?|scalar_one\w*)\(|\.refresh_from_db\(|\b[A-Z][a-z]\w*(?:\.|::)(?:find\w*|where\w*|first\w*|take|pluck|query)\b|->(?:load|loadMissing|fresh)\(|'"$DB"'(?:First|Find|Take|Last|Where|Preload|Raw|Get|Select|Query\w*)\(|'"$JR"'(?:find\w*|get\w*|load|query\w*|createQuery|select\w*)\(|\bRepo\.(?:get\w*|one|all|preload)\b'
WO='\.(?:save|delete)\(\)|\.objects\.(?:create|get_or_create|update_or_create)\(|\.(?:filter|exclude)\([^\n]*\)\.(?:update|delete)\(|\bsession\.(?:flush|commit)\(|\.(?:save!?|update!?|update_columns?|create!?|destroy!?|touch)\b|->(?:save|update|delete|increment|decrement|push)\(|::create\(|'"$DB"'(?:Create|Save|Updates?|UpdateColumns?|Delete|Exec\w*)\(|'"$JR"'(?:save\w*|persist|merge|delete\w*|flush|update)\(|\bRepo\.(?:insert|update|delete)\w*'
CO='\.(?:count|exists)\(\)|\.aggregate\(|\.(?:count|exists\?|sum|average|maximum|minimum)\b(?![(\w])|->\w+\(\)->(?:count|exists|sum|avg|max|min)\(|'"$DB"'Count\(|'"$JR"'(?:count\w*|exists\w*)\(|\bRepo\.aggregate\b'
J=(-t js -t ts -t cs); O=(-T js -T ts -T cs)

# 0. Context, not a detector: files that import the data layer (0a, the triage intersect) and the loading config that
#    decides §1 / §7 verdicts (0b: eager flags, lazy-raise modes, batch loaders, load strategies).
g '0a files that import the data layer'
DL=$(rg -l --pcre2 '@mikro-orm/|\btypeorm\b|@prisma/client|\bsequelize\b|drizzle-orm|\bknex\b|\bmongoose\b|from\s+["\x27](?:pg|mysql2(?:/promise)?)["\x27]|\bdjango\.db\b|\bsqlalchemy\b|ActiveRecord::|Illuminate\\Database|jakarta\.persistence|gorm\.io/gorm|Microsoft\.EntityFrameworkCore|\bEcto\.' "${X[@]}" "${T[@]}" .); printf '%s\n' "$DL" | wc -l
g '0b eager, lazy and batch-loader config'
rg -n -U --pcre2 '@(?:ManyToOne|OneToMany|ManyToMany|OneToOne|Property|Embedded)\((?:[^@;]){0,240}?\beager:\s*true|@(?:ManyToOne|OneToMany|ManyToMany|OneToOne)\([^\n]*\n\s*\w+[!?]?\s*:\s*Promise<|\blazy\s*=\s*["\x27](?:select|dynamic)["\x27]|FetchType\.EAGER|open-in-view|strict_loading\w*|preventLazyLoading|shouldBeStrict|automaticallyEagerLoadRelationships|raiseload|FETCH_(?:RAISE|PEERS)|\bdataloader\s*:|\bloadStrategy\s*:|relationLoadStrategy|default_batch_fetch_size|@BatchSize' "${X[@]}" "${T[@]}" .

# 1. A relation touched through the loop element. 1a JS/TS explicit loads and awaited lazy props; 1b Python two-hop;
#    1c Ruby; 1d PHP / Blade; 1e Java / Kotlin lazy collections; 1f C# lazy proxies; 1g templates; 1h serializers.
g '1a relation per element, JS/TS'
rg -n -U --pcre2 '^([ \t]*+)(?:for\s*(?:await\s*)?\(\s*(?:const|let|var)\s+((?!\w*(?:[Qq]ueue|[Rr]edis|[Cc]ache|[Cc]lient)s?\b)\w+)\s+of\b|[^\n]*\.(?:forEach|map|flatMap)\(\s*async\s*\(?\s*((?!\w*(?:[Qq]ueue|[Rr]edis|[Cc]ache|[Cc]lient)s?\b)\w+))[^\n]*\n(?>\1[ \t]+[^\n]*\n|[ \t]*\n){0,30}?\1[ \t]++(?!//|#|\*|/\*)[^\n]*?\K(?:\bawait\s+(?:\2|\3)\.\w+(?:\.\w+\([^()\n]*\))?\s*(?:[;,)\]]|$)|\b(?:\2|\3)\.\w+\.(?:load|init|loadItems|loadCount|matching)\(|\bawait\s+(?:\2|\3)\.get[A-Z]\w*\(|\bwrap\(\s*(?:\2|\3)\b)' -t js -t ts "${X[@]}" "${T[@]}" .
g '1b Python'
rg -n -U --pcre2 '^([ \t]*+)(?:async\s+)?for\s+(\w+)\b[^\n]*\bin\b[^\n]*:[ \t]*(?:#[^\n]*)?\n(?>\1[ \t]+[^\n]*\n|[ \t]*\n){0,30}?\1[ \t]++(?!//|#|\*|/\*)[^\n]*?\K\b\2\.(?!(?:id|pk)\b)\w+\.(?!(?:isoformat|strftime|lower|upper|strip|split|replace|format|startswith|endswith|append|extend|add|items|keys|values|get|copy|date|time|year|month|day|hour|minute|total_seconds|quantize|hex|encode|decode)\b)\w+' -t py "${X[@]}" "${T[@]}" .
g '1c Ruby'
rg -n -U --pcre2 '^([ \t]*+)[^\n]*\.(?:each|each_with_index|each_with_object|map|flat_map|filter_map|select|reject|sum|group_by|sort_by|find_each|collect)\b[^\n]*?\|\s*(\w+)[^\n]*\n(?>\1[ \t]+[^\n]*\n|[ \t]*\n){0,30}?\1[ \t]++(?!//|#|\*|/\*)[^\n]*?\K\b\2\.\w+\.(?!(?:to_s|to_i|to_f|strftime|iso8601|downcase|upcase|present\?|blank\?|nil\?|round|each|map)\b)\w+' -t ruby "${X[@]}" "${T[@]}" .
g '1d PHP, Blade'
rg -n -U --pcre2 '^([ \t]*+)@?foreach\s*\([^\n]*?\bas\s+(?:\$\w+\s*=>\s*)?\$(\w+)[^\n]*\n(?:[^\n]*\n){0,30}?[^\n]*?\K\$\2->\w+(?:\(\))?->\w+' -t php "${X[@]}" "${T[@]}" .
g '1e Java, Kotlin'
rg -n -U --pcre2 '^([ \t]*+)for\s*\(\s*(?:final\s+)?(?:[\w<>?,.\[\] ]+\s+)?(\w+)\s*(?::|\bin\b)[^\n]*\n(?>\1[ \t]+[^\n]*\n|[ \t]*\n){0,30}?\1[ \t]++(?!//|#|\*|/\*)[^\n]*?\K\b\2\.(?:get[A-Z]\w*\(\)|[a-z]\w*)\.(?:size|stream|forEach|iterator|isEmpty|contains|count|first|sumOf)\b' -t java -t kotlin "${X[@]}" "${T[@]}" .
g '1f C#'
rg -n -U --pcre2 '^([ \t]*+)foreach\s*\(\s*(?:var|[\w<>?,.]+)\s+(\w+)\s+in\b[^\n]*\n(?>\1[ \t]+[^\n]*\n|\1\{[ \t]*\n|[ \t]*\n){0,30}?\1[ \t]++(?!//|#|\*|/\*)[^\n]*?\K(?:\b\2\.[A-Z]\w*\.(?:Count|Any|Where|Select|Sum|First\w*|ToList)\b|\.Entry\(\s*\2\s*\)\.(?:Collection|Reference)\()' -t cs "${X[@]}" "${T[@]}" .
g '1g templates'
rg -n -U --pcre2 '(?:\{%-?\s*for\s+(\w+)\s+in\b|<%-?[^%\n]*\.each\s+do\s*\|(\w+)\|)[^\n]*\n(?:[^\n]*\n){0,40}?[^\n]*?\K(?:\{\{-?\s*\1\.\w+\.\w+|<%=[^%\n]*\b\2\.\w+\.\w+)' -g '*.{html,htm,jinja,jinja2,j2,twig,erb}' "${X[@]}" "${T[@]}" .
g '1h serializers'
rg -n --pcre2 'SerializerMethodField|\bsource\s*=\s*["\x27]\w+\.\w+|\b\w+Serializer\([^)\n]*many\s*=\s*True' -t py "${X[@]}" "${T[@]}" .

# 2. An explicit read (repository / ORM / driver) inside a loop body: 2a await-style stacks, 2b the rest.
g '2a read in a loop, awaited'
rg -n -U --pcre2 "$L$B(?:$RA)" "${J[@]}" "${X[@]}" "${T[@]}" .
g '2b read in a loop, other stacks'
rg -n -U --pcre2 "$L$B(?:$RO)" "${O[@]}" "${X[@]}" "${T[@]}" .
#    2c. No-ESLint fallback for helper-hidden queries: any `await` in a loop body, only in files that import the data layer
#    ($DL). One line per loop; follow each callee to the driver (2a keys on data-verb names and misses `this.summary(o)`).
g '2c any await in a loop of a data-layer file'
printf '%s\n' "$DL" | tr '\n' '\0' | xargs -0 -r rg -n -U --pcre2 "$L$B"'\bawait\b' "${J[@]}"

# 3. Per-element reads fanned out in parallel: Promise.all(xs.map(…)), asyncio.gather(*…), Task.WhenAll(xs.Select(…)).
g '3a parallel read per element'
rg -n -U --pcre2 '^([ \t]*+)[^\n]*?(?:Promise\.(?:all|allSettled)|\bp(?:Map|All)\b|asyncio\.gather|Task\.WhenAll)\s*\((?:[^\n]*?(?:\.(?:map|flatMap|Select)\(|\bfor\b)|[ \t]*\n[ \t]*[\w$.()]+\.(?:map|flatMap|Select)\()(?:[^\n]*?\K|[^\n]*\n(?>\1[ \t]+[^\n]*\n|[ \t]*\n){0,20}?\1[ \t]++(?!//|#|\*|/\*)[^\n]*?\K)(?:\b(?:em|prisma|db|knex|pool|client|tx|trx|manager|queryRunner|session|\w*[Rr]epo\w*|\w*[Ss]ervice|this\.\w+)(?:\.\w+(?:\([^()\n]*\))?)*\.(?:find\w*|findOne\w*|get\w*|load\w*|count\w*|query\w*|execute\w*|exists?\w*|aggregate)\s*[(<]|\b\w+\.objects\.|\bsession\.(?:get|execute|scalars?)\(|(?:Find|First\w*|Single\w*|Count|Any)Async\()' "${X[@]}" "${T[@]}" .

#    3b. The same fan-out with any callee (a use case's `.execute(id)`, a port method, a free function), in the app roots
#    that hold $DL files (apps/api, src, …: a use case calls a port and never imports the ORM itself).
g '3b parallel fan-out through any callee'
DR=($(printf '%s\n' "$DL" | sed -E 's#^\./##; s#^((apps|packages|services|libs|modules)/[^/]+|[^/]+)/.*#\1#' | sort -u))
[ ${#DR[@]} -gt 0 ] && rg -n -U --pcre2 '^[ \t]*+[^\n]*?(?:Promise\.(?:all|allSettled)|\bp(?:Map|All)\b)\s*\((?:[^\n]*?\K\.(?:map|flatMap)\(|[ \t]*\n\K[ \t]*[^\n]*?\.(?:map|flatMap)\()' -t js -t ts "${X[@]}" "${T[@]}" "${DR[@]}"

# 4. GraphQL files (4a) that define field resolvers (4b) and carry no batch loader (4c): read every per-parent resolver.
g '4 GraphQL field resolvers with no batch loader'
rg -l0 --pcre2 '@nestjs/graphql|type-graphql|\bgraphql\b|strawberry|graphene|GraphQL::|gqlgen|@pothos|\bnexus\b' "${X[@]}" "${T[@]}" . | xargs -0 -r rg -l0 --pcre2 '@ResolveField\(|@FieldResolver\(|@SchemaMapping\b|\bdef resolve_\w+\(|@strawberry\.field|^\s*field\s+:\w+|func \(r \*\w+Resolver\) \w+\(ctx context\.Context, obj \*|\bresolve\s*:\s*(?:async\s*)?\(\s*(?:parent|root|obj|source)\b|^\s*\w+\s*:\s*(?:async\s*)?\(\s*(?:parent|root|obj|source)\s*[,)]' | xargs -0 -r rg --files-without-match --pcre2 '\b(?:DataLoader|[Dd]ataloader|BatchLoader|batch_load\w*|load_many|BatchMapping|dataloaden|GraphQL::Batch|loaders?\.)'

# 5. A write per element: save / persist-and-flush / insert / update / upsert / delete.
g '5a write in a loop, awaited'
rg -n -U --pcre2 "$L$B(?:$WA)" "${J[@]}" "${X[@]}" "${T[@]}" .
g '5b write in a loop, other stacks'
rg -n -U --pcre2 "$L$B(?:$WO)" "${O[@]}" "${X[@]}" "${T[@]}" .

# 6. A count / exists / aggregate per element.
g '6a count or exists in a loop, awaited'
rg -n -U --pcre2 "$L$B(?:$CA)" "${J[@]}" "${X[@]}" "${T[@]}" .
g '6b count or exists in a loop, other stacks'
rg -n -U --pcre2 "$L$B(?:$CO)" "${O[@]}" "${X[@]}" "${T[@]}" .

# 7. Two or more collections joined into one statement (7a), and QueryBuilder files with ≥ 2 join-selects (7b).
g '7a several collections joined'
rg -n --pcre2 'populate:\s*\[[^\]\n]*,[^\]\n]*\]|populate:\s*\[\s*["\x27](?:\*|\$infer)|relations:\s*(?:\[[^\]\n]*,|\{[^}\n]*,)|include:\s*\{[^}\n]*:\s*(?:true|\{)[^}\n]*,[^}\n]*:\s*(?:true|\{)|\.Include\([^)\n]*\)(?:\s*\.ThenInclude\([^)\n]*\))*\s*\.Include\(|(?i:join\s+fetch)[^\n]*(?i:join\s+fetch)|\beager_load\(|\bjoinedload\([^\n]*joinedload\(' "${X[@]}" "${T[@]}" .
g '7b query builders with two or more join-selects'
rg -c --pcre2 '\.(?:leftJoinAndSelect|innerJoinAndSelect|joinAndSelect)\(' "${X[@]}" "${T[@]}" . | rg ':(?:[2-9]|\d\d+)$'
g ''
exit $RC
