#!/usr/bin/env bash
# index-coverage-scan.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: index-coverage-scan.sh [root]      root defaults to the current folder; paths print relative to it
#   MAX=60   lines shown per group (0 = all); the full list of a longer group stays in the file it names
#   SCHEMA_SQL=<file>   a schema dump to read as the map
#   QLOG=<file>         a captured ORM query log, read for predicates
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
RUN="$(mktemp -d "${TMPDIR:-/tmp}/index-coverage-scan.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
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

X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/*.min.*' -g '!*.md' -g '!ai/**' -g '!docs/**'
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,scripts,generated,__generated__,temp,locales}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,doc}.*' -g '!**/{*_test,test_*}.*' -g '!**/*.{snap,lock,map,po,json}')
N=(-g '!**/{migrations,migration,migrate,alembic}/**')   # query greps skip migrations; DDL greps keep them
C='^(?!\s*(?://|\*|/\*|#|--))[^\n]*?'                     # the hit is not on a comment line

# 0. Engine, version and ORM (gate 3): the lane table's rows, read from files.
g '0a engine and version'
rg -n --pcre2 -i 'image:\s*["\x27]?\S*(postgres|postgis|mysql|mariadb|mongo)\S*:\S+|engine_version\s*=|\b(postgres|mysql)_?version\s*[:=]' -g '*.{yml,yaml,tf,tfvars,env}' -g '!**/node_modules/**' .
g '0b ORM and driver'
rg -n --pcre2 '"(@mikro-orm/\w+|typeorm|@prisma/client|sequelize|drizzle-orm|knex|mongoose)"\s*:|^\s*(django|sqlalchemy|alembic)\b|gem\s+["\x27](rails|activerecord)["\x27]|"laravel/framework"|hibernate-core|spring-boot-starter-data-jpa|gorm\.io/gorm|Microsoft\.EntityFrameworkCore|provider\s*=\s*"(postgresql|mysql|sqlite|mongodb)"' -g '{package.json,pyproject.toml,requirements*.txt,Gemfile,composer.json,pom.xml,build.gradle*,go.mod,*.csproj,*.prisma}' -g '!**/node_modules/**' .

# H0. The schema map (database pack script index-coverage-scan/scripts/schema-map.py): a MikroORM `.snapshot-*.json` plus a
#     replay of the migrations written after its horizon, else every migration's up() with `${…}` names resolved and
#     template loops unrolled. H reads it instead of the files it covers. NOT-RUN = interpolated DDL is invisible to H.
g 'H0 schema map'
SM="$HERE/../../index-coverage-scan/scripts/schema-map.py"
if command -v python3 >/dev/null 2>&1 && [ -f "$SM" ] && python3 -I -B "$SM" . > "$RUN/schema.sql"; then export SCHEMA_SQL="$RUN/schema.sql"; grep '^-- schema-map [lhr]' "$SCHEMA_SQL"; else unset SCHEMA_SQL; echo 'schema-map NOT-RUN (python3 or schema-map.py absent): H parses the migrations; ${...} names stay invisible'; fi

# H. Schema-and-predicate map. Parses CREATE TABLE / ALTER TABLE / CREATE INDEX / DROP (SQL, and SQL inside addSql(),
#    queryRunner.query(), knex.raw()), Prisma models and Rails schema.rb, in path order, skipping down()/downgrade
#    bodies, then H0's map. Then raw-SQL `FROM t WHERE … ORDER BY …` in code. Extra arguments are captured query logs (R2).
g 'H foreign keys and predicates with no index'
python3 -I -B "$HERE/index-facts.py" . ${QLOG:+"$QLOG"}

# 1. ORM relation declarations (entity-first repos have no SQL for H to read) and the switches that turn an index off.
g '1a ORM relations'
rg -n --pcre2 '@(ManyToOne|OneToOne|JoinColumn)\(|\bmodels\.(ForeignKey|OneToOneField)\(|^\s*(belongs_to|t\.references|add_reference)\b|\bforeignId(For)?\(|->foreign\(|\.references\(\s*(\(\)\s*=>|["\x27])|\bHasForeignKey\(|\bgorm:"[^"]*foreignKey|\bbelongsTo\(\s*\w+' "${X[@]}" .
g '1b index switched off'
rg -n --pcre2 'ForeignKey\([^)]*db_index\s*=\s*False|\b(add_reference|t\.references)\b[^\n]*index:\s*false|relationMode\s*=\s*"prisma"' "${X[@]}" .
#    1c. References kept as scalar uuid properties (`@Property({ type: 'uuid' }) orderId`): one count line, then the top files.
g '1c references kept as plain uuid'
rg -c -U --pcre2 '@Property\(\s*\{[^}]*\btype:\s*["\x27]uuid["\x27][^}]*\}\s*\)\s*(?:readonly\s+)?(?!tenantId\b)\w+Id[!?]?\s*:' "${X[@]}" . | sort -t: -k2 -nr | awk -F: '{s+=$2; if (NR<=5) top=top" "$0} END {print s+0" scalar uuid *Id properties in "NR" files (relation candidates on entity-first repos):"top}'

# 2. Access paths in ORM code. 2a: sorted queries (the filter + sort pair is the composite question; read each
#    query's filter). 2b: Spring Data derived finders spell their columns. 2c: worker polls and claims run every tick
#    (a status literal only inside a query call or a `where: {` object, SQL `WHERE status =`, or SKIP LOCKED).
g '2a sorted queries'
rg -n --pcre2 "$C"'(?:\border(?:By)?\s*:\s*[\[{]|\.(?:orderBy|addOrderBy|order_by|OrderBy|Order)\(\s*[\[{"\x27`:]|\bORDER\s+BY\b)' "${N[@]}" "${X[@]}" .
g '2b derived finders'
rg -n --pcre2 '\b(find|read|get|query|search|stream|count|exists|delete)(First|Top)?\d*(Distinct)?(All)?By[A-Z]\w*\s*\(' -t java -t kotlin "${X[@]}" .
g '2c worker polls and claims'
rg -n -U --pcre2 "$C"'(?:\b(?:(?:find\w*|count\w*|native(?:Update|Delete)|(?:update|delete)Many|where|andWhere|orWhere|exists\w*)\s*\(|where\s*:\s*\{)(?:[^;()]|\([^;()]*\)){0,240}?\K\b(?i:status|state)\b["\x27`]?\s*(?::|=>)\s*["\x27](?i:pending|queued|new|ready|scheduled|retrying|waiting)["\x27]|\b(?i:where)\b[^\n]{0,80}\b(?i:status|state)\b["`]?\s*(?:=|in\b)[^\n]{0,40}\b(?i:pending|queued|ready|scheduled)\b|(?i:for\s+update\s+skip\s+locked))' "${N[@]}" "${X[@]}" -g '!**/*.{yml,yaml}' .

# 4. ORM-declared indexes, for the lanes H does not parse (decorators, Meta.indexes, fluent builders, tags).
g '4 ORM-declared indexes'
rg -n --pcre2 '@Index\(|@Unique\(|\bmodels\.(Index|UniqueConstraint)\(|\bindex_together\b|^\s*(add_index|t\.index)\b|->(index|unique)\(|@Table\([^)]*indexes\s*=|\bHasIndex\(|\bgorm:"[^"]*index|\b(uniqueIndex|index)\(\s*["\x27]\w+["\x27]\s*\)\.on\(' "${X[@]}" .

# 6. Predicates that need an expression or partial index: functions on a column, case-insensitive match, and the
#    soft-delete or status filter every query repeats (a partial-index candidate).
g '6a function on a column'
rg -n --pcre2 "$C"'(?:\b(?i:lower|upper|date_trunc|coalesce|cast|btrim|trim|unaccent)\s*\(\s*["\x60]?[\w.]+["\x60]?\s*(?:\)|::\w+\)?|,[^)]{0,30}\))\s*(?i:=|<|>|\bin\b|\bi?like\b)|(?-i:DATE)\(\s*[\w."]+\s*\)\s*=|\bmode\s*:\s*["\x27]insensitive["\x27]|__(?:iexact|istartswith|date|year|month)\b|\$ilike\b)' "${N[@]}" "${X[@]}" .
g '6b filter every query repeats'
rg -n --pcre2 '\bdeleted_?[aA]t\b["`]?\s*(?:(?i:IS\s+NULL)|:\s*null|===?\s*null)|@Filter\(|@SQLRestriction|@Where\(|\bdefault_scope\b|\bSoftDeletes\b|\bparanoid\s*:\s*true' "${N[@]}" "${X[@]}" .

# 8. Partitioned tables (the live lane's lock-manager row needs them; window functions do not match).
g '8 partitioned tables'
rg -n --pcre2 -i '\)\s*partition\s+by\s+(range|list|hash)\s*\(|\bpartition\s+of\s+["\x60]?[\w.]+["\x60]?\s+(for\s+values|default)\b|\bpg_partman\b|\bcreate_parent\s*\(' "${X[@]}" .
g ''
exit $RC
