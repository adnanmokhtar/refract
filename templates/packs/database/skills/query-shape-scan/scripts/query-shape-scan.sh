#!/usr/bin/env bash
# query-shape-scan.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: query-shape-scan.sh [root]      root defaults to the current folder; paths print relative to it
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
RUN="$(mktemp -d "${TMPDIR:-/tmp}/query-shape-scan.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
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
   -g '!**/.venv/**' -g '!**/*.min.*' -g '!**/*.{md,lock,map,svg,json,snap,yml,yaml}')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,migrations,migrate,locales,i18n,generated,__generated__,.prisma,temp}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,doc}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!ai/**' -g '!docs/**')
C='^(?![ \t]*+(?://|/?\*|#(?!\{)|--|<!--))[^\n]*?'      # skip comment lines: JSDoc, docstrings and SQL comments quote queries
LIM='take|limit|first|last|top|perPage|per_page|pageSize|page_size|paginate|cursor|offset|skip|batchSize|chunk|\$in|in'
SQ='(?i:select)\s+(?:distinct\s+)?(?:\*|[\w."]+\s*(?:,|\bas\b|\bfrom\b|\()|\w+\()'   # a select list, not the English word

# 1. Unbounded reads. 1a JS/TS list calls with no cap option up to the statement's `);` (an id-set `$in` / `in:` is §7's);
#    1b SQL literals with no LIMIT (catalog tables, aggregates and `WHERE id =` lookups dropped); 1c other stacks;
#    1d DRF list views and whether a default paginator exists; 1e a cap read raw from the request; 1f a filter that can vanish.
g '1a list read with no cap, JS/TS'
rg -n -U --pcre2 "$C"'\K(?:\bem|\bprisma\.\w+|\b\w*(?:[Rr]epo|[Rr]epository)\b|\bmanager|\bdb\.query\.\w+|\b[A-Z][a-z]\w*)\.(?:findMany|findAll|findAndCount\w*|find|findBy)\s*(?:<[^>\n]*>)?\((?=(?:(?!\b(?:'"$LIM"')\b\s*:)[^;])*?\)\s*;)|'"$C"'\K\.(?:getMany|getManyAndCount)\(\)|'"$C"'\K\bdb\.select\([^)\n]*\)\.from\((?=(?:(?!\.limit\()[^;])*;)' -t js -t ts "${X[@]}" "${T[@]}" .
Q1B="$C"'\K([\x22\x27\x60])\s*(?!(?i:select)\s+(?:distinct\s+)?(?i:count|exists|max|min|sum|avg)\s*\()'"$SQ"'(?=(?:(?!\1|\b(?i:from)\b)[\s\S])*?\b(?i:from)\b\s+(?!(?i:information_schema|pg_\w+|sqlite_master|sys\.)))(?!(?:(?!\1|\b(?i:from)\b)[\s\S])*?\b(?i:count|exists|max|min|sum|avg)\s*\()(?!(?:(?!\1)[\s\S])*?\b(?i:limit|fetch\s+first|top\s*\(?\d)\b)(?!(?:(?!\1)[\s\S])*?\b(?i:where)\s+(?:\w+\.)?(?i:id)\s*=\s*(?:\$\d+|\?|:\w+|%s|@\w+))'   # a leading aggregate (`select count(*)`, `select exists (`) is tested before $SQ consumes it
g '1b SELECT with no LIMIT'
rg -n -U --pcre2 "$Q1B" -g '!**/scripts/**' "${X[@]}" "${T[@]}" .
rg -c -U --pcre2 "$Q1B" -g '**/scripts/**' "${X[@]}" "${T[@]}" . | awk -F: '{s+=$2} END {print "1b scripts/: " s+0 " statements in " NR " files (dev tools: one read shows no production entry point imports them)"}'
g '1c list read with no cap, other stacks'
rg -n --pcre2 "$C"'(?<!\w)(?:\w+\.objects\.(?:all|filter|exclude)\([^\n]*\)(?!\s*\[|[^\n]*\.(?:iterator|first|get|exists|count|aggregate|update|delete)\()|\.scalars\([^)\n]*\)\.all\(\)|\bsession\.query\([^\n]*\.all\(\)|\b[A-Z][a-z]\w*\.(?:all|where\([^\n]*\))(?![^\n]*\b(?:limit|page|find_each|in_batches|find_in_batches|first|take|count|exists\?|pluck)\b)|::all\(\)|->get\(\)|\bfindAll\(\s*\)|\bList<\w+>\s+find\w*By\w*\((?![^)\n]*Pageable)|\.Find\(&\w+\)(?![^\n]*Limit)|\.ToList(?:Async)?\(\))(?![^\n]*\b(?:'"$LIM"'|Take|Limit|paginate|cursorPaginate|chunkById|lazyById|iterator)\b)' -T js -T ts "${X[@]}" "${T[@]}" .
#    1g. Project persistence wrappers (`projectMany(em, { … })`, `queryList(…)`, `listAll(…)`): calls with no cap key anywhere in
#    their balanced argument list (PCRE recursion, so a nested `where: { … }` does not end the scan). One line per call.
CAP='take|limit|first|top|perPage|per_page|pageSize|page_size|paginate|cursor|batchSize|chunk'
g '1g wrapper list calls with no cap'
rg -n -U --pcre2 "$C"'\K\b(?:project|list|fetch|load|query|select)(?:Many|All|Rows|List)\w*(?=\s*(?:<[^>\n]*>)?(\((?:(?!\b(?:'"$CAP"')\b\s*[:,}])[^()]|(?1))*+\)))' -t js -t ts "${X[@]}" "${T[@]}" .
g '1d DRF list views and paginators'
rg -n --pcre2 'class \w+\((?:[\w.]+\.)?(?:ListAPIView|ListCreateAPIView|ModelViewSet|ReadOnlyModelViewSet|ListModelMixin)\b|DEFAULT_PAGINATION_CLASS|pagination_class\s*=\s*None' -t py "${X[@]}" "${T[@]}" .
g '1e cap taken raw from the request'
rg -n --pcre2 "$C"'(?:\b(?:take|limit|first|perPage|pageSize|per_page|page_size)\s*[:=(]\s*(?:Number\(|parseInt\(|\+|int\(|Integer\.parseInt\()?\s*(?:req|request)\.(?:query|body|params|GET|args|form)\b|\brequest\.(?:GET|args|query_params)\.get\(\s*["\x27](?:limit|page_size|per_page|size)["\x27]|\$request->(?:input|query|get)\(\s*["\x27](?:limit|per_page|page_size|size)["\x27]|\bparams\[:(?:limit|per_page|page_size)\])(?![^\n]*\b(?:min|clamp|Math\.min|max)\b)' "${X[@]}" "${T[@]}" .
g '1f filter that can vanish'
rg -n --pcre2 "$C"'\.(?:findMany|findFirst|find(?:One)?(?:By)?|count|updateMany|deleteMany|update|delete)\(\s*\{\s*(?:where:\s*\{)?\s*\w+:\s*(?:req|params|query|body|dto|input)\.\w+\s*[,}]' -t js -t ts "${X[@]}" "${T[@]}" .

# 2. OFFSET pagination: skip / offset options (and the shorthand `{ offset, limit }`), `qb.limit(n, offset)`, OFFSET in SQL,
#    offset-style paginators (the shorthand only beside a limit/take/pageSize on the line). A shared page kernel shows up
#    here once: every list through it inherits its verdict.
g '2 OFFSET paging'
rg -n --pcre2 "$C"'(?:\b(?:skip|offset)\s*:\s*(?!(?:number|string|integer|boolean)\b|\{)[\w(]|\b(?:limit|take|pageSize|page)\b[^\n]{0,60}\boffset\s*[,}]|\boffset\s*[,}][^\n]{0,60}\b(?:limit|take|pageSize)\b|\.limit\(\s*[^,()\n]+,\s*\w+\s*\)|\.(?:offset|skip|Skip|Offset)\(\s*[^)\s]|(?i:\boffset\s+(?:\$\d|\?|:\w|%s|\$\{|\{))|\b(?:PageNumberPagination|LimitOffsetPagination|PageRequest\.of)\b|->paginate\(|\[\s*\w*(?:offset|start)\w*\s*:\s*\w)' -T css -T html "${X[@]}" "${T[@]}" .

# 3. Over-fetch. 3a SELECT * ; 3b rows loaded only to be counted; 3c files declaring wide columns, most first (cross them with 1a–1c).
g '3a SELECT *'
rg -n --pcre2 "$C"'(?:(?i:\bselect\s+(?:distinct\s+)?(?:\w+\.)?\*\s+from\b)|\.select\(\s*["\x27](?:\w+\.)?\*["\x27]\s*\))' "${X[@]}" "${T[@]}" .
g '3b rows loaded to be counted'
rg -n -U --pcre2 '(?:const|let|var)\s+(\w+)\s*=\s*await\s+[^\n]*?\.(?:find\w*|getMany|query|all)\b[^\n]*\n(?:[^\n]*\n){0,10}?[^\n]*?\K\b\1\.length\b(?![^\n]*\b\1\b(?!\.length))|\blen\(\s*(?:\w+\.)*(?:objects\.\w+|all)\([^\n]*\)\s*\)|\.(?:all|where\([^\n]*\))\.(?:length|size)\b|->get\(\)->count\(\)|\.ToList\(\)\.Count\b' "${X[@]}" "${T[@]}" .
g '3c wide columns, per file'
rg -c --pcre2 "$C"'(?:\b(?:type|columnType)\s*:\s*["\x27](?:json|jsonb|text|bytea|blob|longtext|mediumtext)["\x27](?![^\n]*\blazy\s*:\s*true)|\b(?:JSONField|BinaryField|TextField)\(|^\s+\w+\s+(?:Json|Bytes)\??\s|\b(?:jsonb?|bytea|text|blob)\(\s*["\x27]\w+["\x27]|\b(?:Column|mapped_column)\(\s*(?:JSONB?|Text|LargeBinary)\b|@Lob\b|columnDefinition\s*=\s*"(?:json|jsonb|text|bytea))' "${X[@]}" "${T[@]}" . | sort -t: -k2 -nr | head -20

# 4. Predicates no plain index serves. 4a a function around a column; 4b a leading wildcard; 4c ORM spellings of both;
#    4d NOT IN (subquery); 4e context: the search indexes that already exist (migrations included on purpose).
g '4a function around a column'
rg -n --pcre2 "$C"'(?i:(?:\b(?:where|and|or|on|having|when|not)\s+\(?\s*|[\x22\x27\x60]\s*)\K\b(?:lower|upper|date|cast|coalesce|to_char|trim|date_trunc|extract|substr(?:ing)?|concat|unaccent)\s*\(\s*["\x60]?[a-z_][\w.]*["\x60]?\s*(?:\)|,[^)\n]*\)|\s+as\s+\w+\))\s*(?:=|<>|!=|<=?|>=?|\bi?like\b|\bin\b|\bbetween\b))' "${X[@]}" "${T[@]}" .
g '4b leading wildcard'
rg -n --pcre2 "$C"'(?:(?i:\bi?like\s+(?:["\x27]%|concat\(\s*["\x27]%|["\x27]%["\x27]\s*\|\|))|["\x27\x60]%["\x27\x60]?\s*(?:\+|\.|\|\|)|\x60%\$\{|f["\x27]%\{|"%#\{|["\x27]%["\x27]\s*\.\s*\$|"%"\s*\+)' "${X[@]}" "${T[@]}" .
g '4c ORM contains, case-insensitive'
rg -n --pcre2 "$C"'(?:\$re\s*:|(?<![\w$])(?:contains|endsWith)\s*:\s*\w|mode\s*:\s*["\x27]insensitive|\bI?Like\(\s*\x60%|\[Op\.(?:i?like|substring|endsWith|iRegexp|regexp)\]|__(?:i?contains|iendswith|iexact|i?regex|year|month|day|date|week_day)\b|\bwhere\(\s*["\x27](?i:lower)\(|\bfind\w*(?:Containing|Like|IgnoreCase)\w*\(|EF\.Functions\.Like\(|\.ToLower\(\)\s*==)' "${X[@]}" "${T[@]}" .
g '4d NOT IN (subquery)'
rg -n --pcre2 "$C"'(?i:\bnot\s+in\s*\(\s*select\b)' "${X[@]}" "${T[@]}" .
g '4e search indexes that exist'
rg -n --pcre2 '(?i:gin_trgm_ops|gist_trgm_ops|\bpg_trgm\b|text_pattern_ops|varchar_pattern_ops|\bcitext\b|create\s+(?:unique\s+)?index[^\n]*\(\s*(?:lower|upper|unaccent)\s*\(|to_tsvector|\bFULLTEXT\b)' "${X[@]}" -g '!ai/**' -g '!docs/**' .
#    4e′. Which of those still exist: a create later dropped by name is not a control. The schema map (index-coverage-scan H0)
#    holds only live objects; without it, each 4e index name is grepped for a later `drop index`.
SM="$HERE/../../index-coverage-scan/scripts/schema-map.py"
g '4e2 of those, still live'
if command -v python3 >/dev/null 2>&1 && [ -f "$SM" ] && python3 -I -B "$SM" . > "$RUN/schema.sql"; then grep -i -B1 -E 'gin_trgm_ops|gist_trgm_ops|_pattern_ops|\((lower|upper|unaccent)\(|to_tsvector' "$RUN/schema.sql" | grep -v '^--$' || echo '4e′: no search index in the live schema'; else echo "4e′ NOT-RUN (schema-map.py absent): pair each 4e name with rg -n 'drop\s+index[^;]*<name>'"; fi

# 5. A fetched result filtered / sorted / aggregated / sliced in application code (5a JS/TS, 5b other stacks).
g '5a filter, sort or page in code, JS/TS'
rg -n -U --pcre2 '(?:const|let|var)\s+(\w+)\s*=\s*await\s+[^\n]*?\.(?:find\w*|getMany\w*|query\w*)\b[^\n]*\n(?:[^\n]*\n){0,10}?[^\n]*?\K\b\1\.(?:filter|sort|reduce|slice|toSorted)\(|\(await\s+[^\n]*?\.(?:find\w*|getMany\w*|query\w*)\([^\n]*\)\)\.(?:filter|sort|reduce|slice)\(' -t js -t ts "${X[@]}" "${T[@]}" .
g '5b filter, sort or page in code, other stacks'
rg -n --pcre2 "$C"'(?:\b(?:sum|max|min|sorted|len)\(\s*\[?[^\n]*\bfor\s+\w+\s+in\s+[\w.]*objects\.|\[[^\n]*\bfor\s+\w+\s+in\s+[\w.]*objects\.\w+\([^\n]*\bif\b|\.(?:all|to_a)\.(?:select|reject|sort_by|sum|group_by|max_by|min_by)\b|(?:::all\(\)|->get\(\))->(?:filter|where|sortBy\w*|sum|groupBy|slice|take|first)\(|findAll\(\)\.stream\(\)\.(?:filter|sorted|limit|skip)|\.(?:ToList|AsEnumerable)\(\)\.(?:Where|OrderBy\w*|Skip|Take|Sum|Count)\()' -T js -T ts "${X[@]}" "${T[@]}" .

# 6. A count compared with zero (6a); an exact total computed beside every page (6b).
g '6a count compared with zero'
rg -n -U --pcre2 "$C"'(?:\bcount\w*\((?:[^()]|\((?:[^()]|\([^()]*\))*\)){0,400}?\)\)?\s*(?:>\s*0|>=\s*1|!==?\s*0|===?\s*0|<\s*1)\b|\.count\b\s*(?:>\s*0|>=\s*1|==\s*0|!=\s*0)|\bif\s*\(?\s*!?\s*(?:await\s+)?[\w.]+\.count\w*\()' "${X[@]}" "${T[@]}" .
g '6b exact total per page'
rg -n --pcre2 "$C"'(?:\b(?:findAndCount\w*|getManyAndCount|findAndCountAll|findByCursor)\(|\bEXACT_COUNT\b|\bcount\s*:\s*EXACT\w*|\bPage<\w+>|->paginate\(|\bPageNumberPagination\b|\$transaction\(\s*\[[^\]\n]*\.count\()' "${X[@]}" "${T[@]}" .

# 7. IN lists: 7a sized by the request; 7b sized by an earlier result (`.map(`); 7c every IN spelling, files ranked by count.
g '7a IN list sized by the request'
rg -n --pcre2 "$C"'(?:\$in\s*:|\bin\s*:|\bIn\(|\binArray\([^,]+,|\bwhereIn\([^,]+,|\[Op\.in\]\s*:|__in\s*=|\.where\(\s*\w+:)\s*(?:dto|body|input|args|params|query|request|req\.(?:body|query))\.\w+' "${X[@]}" "${T[@]}" .
g '7b IN list sized by an earlier result'
rg -n --pcre2 "$C"'(?:\$in\s*:|\bin\s*:|\bIn\(|\binArray\([^,]+,|\bwhereIn\([^,]+,|\[Op\.in\]\s*:|__in\s*=)\s*(?:\[\s*\.\.\.)?[\w.]+\.(?:map|flatMap)\(' "${X[@]}" "${T[@]}" .
g '7c every IN, per file'
rg -c --pcre2 "$C"'(?:\$in\s*:\s*(?!\[)[\w.]|\bin\s*:\s*(?!\[)[\w.]+\s*[,}]|\b(?:In|inArray|whereIn|ANY)\(\s*(?!\[)[\w.]+|\[Op\.in\]\s*:\s*(?!\[)\w|(?i:\bin\s*\(\s*(?:\$\{|\?\)|:\w+\)|%s\)))|= ANY\(\s*\$\d|__in\s*=\s*(?!\[)\w)' "${X[@]}" "${T[@]}" . | sort -t: -k2 -nr | head -20

# 8. One non-unique sort key on a paged read: 8a SQL and JS option objects, 8b chained builders.
g '8a one sort key, SQL and options'
rg -n -U --pcre2 "$C"'\K(?:(?i:order\s+by\s+(?!id\b)[\w."]+(?:\s+(?:asc|desc))?(?:\s+nulls\s+(?:first|last))?)(?=\s*(?i:limit|offset|fetch)\b)|orderBy\s*:\s*\{\s*["\x27]?(?!id\b|uuid\b)\w+["\x27]?\s*:\s*[^,{}\n]+\}(?=[^;]*?\b(?:take|skip|limit|offset|first|after|cursor)\s*[:,}]))' "${X[@]}" "${T[@]}" .
g '8b one sort key, builders'
rg -n --pcre2 "$C"'(?:\.order_by\(\s*["\x27]-?(?!id\b|pk\b)\w+["\x27]\s*\)|\.order\(\s*(?::(?!id\b)\w+|(?!id\b)\w+:\s*:\w+|["\x27](?!id\b)\w+(?:\s+(?:asc|desc))?["\x27])\s*\)|->(?:orderBy|orderByDesc|latest|oldest)\(\s*(?:["\x27](?!id\b)\w+["\x27](?:\s*,\s*["\x27](?:asc|desc)["\x27])?)?\s*\)|\.OrderBy(?:Descending)?\([^)\n]*\))(?=[^\n]*(?:\.limit\(|\.page\(|->(?:paginate|simplePaginate|skip|take|limit)\(|\.Skip\(|\.Take\(|\[\s*\w*\s*:))' -T js -T ts "${X[@]}" "${T[@]}" .
g ''
exit $RC
