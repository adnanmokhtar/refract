#!/usr/bin/env bash
# schema-integrity-scan.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: schema-integrity-scan.sh [root]      root defaults to the current folder; paths print relative to it
#   MAX=60   lines shown per group (0 = all); the full list of a longer group stays in the file it names
#   SCHEMA_SQL=<file>   a schema dump to read as the map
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
RUN="$(mktemp -d "${TMPDIR:-/tmp}/schema-integrity-scan.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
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
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,generated,__generated__,temp,locales}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,doc}.*' -g '!**/{*_test,test_*}.*' -g '!**/*.{snap,lock,map,po,json}')
C='^(?!\s*(?://|\*|/\*|#|--))[^\n]*?'      # the hit is not on a comment line
M='price|amount|total|sub_?total|balance|cost|fee|tax|discount|credit|debit|payout|refund|salary|commission'

# H0. The schema map (index-coverage-scan/scripts/schema-map.py; index-coverage-scan § Pre-flight H0 says what it holds): a MikroORM
#     snapshot plus the migrations after its horizon, else every migration's up() with `${…}` names resolved.
g 'H0 schema map'
SM="$HERE/../../index-coverage-scan/scripts/schema-map.py"
if command -v python3 >/dev/null 2>&1 && [ -f "$SM" ] && python3 -I -B "$SM" . > "$RUN/schema.sql"; then export SCHEMA_SQL="$RUN/schema.sql"; grep '^-- schema-map [lhr]' "$SCHEMA_SQL"; else unset SCHEMA_SQL; echo 'schema-map NOT-RUN (python3 or schema-map.py absent): H parses the migrations; ${...} names stay invisible'; fi

# H. Schema map: CREATE/ALTER/DROP TABLE and CREATE UNIQUE INDEX (SQL, and SQL inside addSql(), queryRunner.query(),
#    knex.raw()), Prisma models, Django models, Rails db/schema.rb, in path order, skipping down()/downgrade bodies, then
#    H0's map instead of the files it covers. It applies ALTER COLUMN TYPE / SET NOT NULL / DROP COLUMN / DROP TABLE.
g 'H constraint facts per table'
python3 -I -B "$HERE/schema-facts.py" .

# 1. ORM and engine switches that drop the DB-level FK, plus integrity-free modelling (polymorphic, generic FK).
g '1 foreign keys switched off, polymorphic links'
rg -n --pcre2 "$C"'(?:relationMode\s*=\s*"prisma"|(?:createF|f)oreignKeyConstraints?\s*:\s*false|db_constraint\s*=\s*False|\bconstraints\s*:\s*false|DisableForeignKeyConstraintWhenMigrating\s*:\s*true|ConstraintMode\.NO_CONSTRAINT|(?i:foreign_key_checks)\s*=\s*0|(?i:engine\s*=\s*MyISAM)|(?i:\bNOT\s+ENFORCED\b)|\bpolymorphic:\s*true|\bmorphTo\(|\bGenericForeignKey\(|(?i:PRAGMA\s+foreign_keys))' "${X[@]}" .
# 3. Code that assumes uniqueness: model validations and find-or-create (the race itself is logic-race-scan §7's).
g '3 uniqueness assumed in code'
rg -n --pcre2 "$C"'(?:\buniqueness:\s*(?:true|\{)|\bvalidates_uniqueness_of\b|\bRule::unique\(|\bunique:[a-z_]+|\b(?:findOrCreate|find_or_create_by|get_or_create|update_or_create|firstOrCreate|updateOrCreate|FirstOrCreate)\b|\bupsert(?:Many)?\()' "${X[@]}" .
# 4. Money typed as binary float in ORM declarations H does not parse (decorators, SQLAlchemy, JPA, Go, Laravel, Rails).
# 3b. Lookups that expect one row, find-or-create and upserts by a column other than the key: is each such column UNIQUE in H?
g '3b one row looked up by a column: is it unique?'
rg -n --pcre2 "$C"'(?:\b(?:findOne\w*|findFirst\w*|findUnique\w*|getOne\w*|upsert\w*|firstOrCreate|updateOrCreate|FirstOrDefault\w*|SingleOrDefault\w*)\(\s*(?:[\w.]+\s*,\s*)?(?:\{\s*(?:where\s*:\s*\{\s*)?|\[\s*["\x27]|\w+\s*=>\s*\w+\.)(?!id\b|pk\b|Id\b)\w+|\.(?:get|get_or_create|update_or_create)\(\s*(?!id\b|pk\b)\w+\s*=|\b(?:find_by|find_or_create_by|find_or_initialize_by|create_or_find_by)!?[ (]\s*:?(?!id\b)\w+|\bOptional<\w+>\s+findBy(?!Id\b)\w+\(|(?i:\bon\s+conflict\s*\(|\bon\s+duplicate\s+key\b))' "${X[@]}" .
g '4 money as binary float'
rg -n -i --pcre2 "$C"'(?:\b\w*(?:'"$M"')\w*\b["\x27\x60]?\s*[:=\s]\s*(?:[\w.]*\(\s*)?(?:\w+\.)?(?:double precision|float[48]?|float32|float64|real|double|FloatField|Float)\b|\b(?:double|float|float32|float64)\s+\w*(?:'"$M"')|\b(?:type|columnType)\s*:\s*["\x27](?:double(?: precision)?|float[48]?|real|money)["\x27]|\bColumn\(\s*["\x27](?:double(?: precision)?|float[48]?|real)["\x27]|->(?:float|double)\(\s*["\x27]\w*(?:'"$M"')|\bt\.float\s+[:"\x27]\w*(?:'"$M"'))' "${X[@]}" .
# 5. Time semantics set in code or config: naive-time switches, wall-clock column types, inclusive BETWEEN on instants.
g '5 time semantics'
rg -n --pcre2 "$C"'(?:\bUSE_TZ\s*=\s*False|\bforceUtcTimezone\s*:\s*false|@(?:CreateDateColumn|UpdateDateColumn|DeleteDateColumn)\(\s*\)|\btype\s*:\s*["\x27]timestamp["\x27]|->timestamp\(|\bdatetime_type\b|\bparseTime=|\bjdbc\.time_zone\b|(?i:\bBETWEEN\b)[^\n]{0,60}\b\w+_at\b)' "${X[@]}" .
# 6. Domain constraints the engine or ORM silently drops: ordinal enums, non-strict MySQL, IGNORE writes.
g '6 constraints dropped in silence'
rg -n --pcre2 "$C"'(?:@Enumerated(?!\(\s*EnumType\.STRING)|(?i:sql_mode)\s*[=:]|(?i:\b(?:INSERT|UPDATE)\s+IGNORE\b))' "${X[@]}" .
# 7. 32-bit primary keys declared in the ORM (H covers SQL, Prisma, Django and schema.rb).
g '7 32-bit keys'
rg -n --pcre2 "$C"'(?:@PrimaryGeneratedColumn\(\s*(?:["\x27]increment["\x27])?\s*\)|\.increments\(|->increments\(|\bmodels\.AutoField\b|DEFAULT_AUTO_FIELD\s*=\s*["\x27]django\.db\.models\.AutoField|\b(?:Integer|int)\s+id\s*;)' "${X[@]}" .
# 8. Auto-sync and schema-destroying commands. Deploy surfaces are included on purpose: package.json scripts,
#    Dockerfiles, CI and k8s manifests are where these reach production.
g '8 schema sync and destroy commands'
rg -n --pcre2 "$C"'(?:\bsynchronize\s*:\s*true|\bdropSchema\s*:\s*true|\bdb\s+push\b|--accept-data-loss|\bmigrate\s+reset\b|--force-reset|hbm2ddl\.auto\s*[=:]\s*["\x27]?(?:update|create|create-drop)|ddl-auto\s*[=:]\s*["\x27]?(?:update|create|create-drop)|\.sync\(\s*\{[^}]*\b(?:alter|force)\s*:\s*true|\bcreate_all\(|getSchemaGenerator\(\)\s*\.\s*(?:updateSchema|createSchema|refreshDatabase|dropSchema)|\bschema:(?:update|fresh|drop)\b[^\n]*(?:--run|-r\b)|\bmigrate:(?:fresh|reset)\b|\bdb:(?:wipe|schema:load)\b|\bdrizzle-kit\s+push\b|\.AutoMigrate\(|\bEnsureCreated(?:Async)?\()' -g '!**/node_modules/**' -g '!**/{test,tests,__tests__,spec,e2e}/**' -g '!**/*.{spec,test,e2e-spec}.*' -g '!*.md' -g '!ai/**' -g '!docs/**' .
# 9. Soft-delete escapes and raw paths that carry no ORM filter (H lists raw reads of soft-delete tables).
g '9 soft-delete escapes'
rg -n --pcre2 "$C"'(?:\bwithDeleted\(|\bunscoped\b|\bwithTrashed\(|\bonlyTrashed\(|\bUnscoped\(\)|\bfilters\s*:\s*(?:false|\{[^}]*:\s*false)|\ball_objects\b|\b_base_manager\b|\bparanoid\s*:\s*false|\bIgnoreQueryFilters\(\)|\bcreateNativeQuery\(|\$queryRaw(?:Unsafe)?\b|\bknex\.raw\(|\bem\.execute\(|\bDB::(?:select|table)\()' "${X[@]}" .
# 9b. Hand-rolled soft delete (an entity with a deletedAt / isDeleted property and no @Filter, @DeleteDateColumn, paranoid or
#     SoftDeletes): its ORM reads that never name the column. Each must carry the predicate or be an admin/restore path.
g '9b hand-rolled soft delete: reads that skip it'
SD=$(rg -l --pcre2 '^\s*(?:deletedAt|isDeleted|deleted_at|is_deleted)[!?]?\s*[:=]' -t ts -t js -t py "${X[@]}" . | xargs -r rg --files-without-match --pcre2 '@Filter\(|@DeleteDateColumn|paranoid\s*:\s*true|SoftDeletes|@SQLRestriction' | xargs -r rg -o --no-filename --pcre2 '\bclass\s+\K\w+' | sort -u | head -40 | paste -sd'|' -)
[ -n "$SD" ] && rg -n -U --pcre2 "$C"'\b(?:find\w*|count\w*|exists\w*|getReference)\s*\(\s*(?:'"$SD"')\b\s*,(?:(?!deleted|isDeleted|isActive)[^;])*?\)\s*[;,)]' "${X[@]}" . || echo '9b: no hand-rolled soft-delete entity'
# 10. Files that implement retention or erasure. Zero files means no mechanism: every PII table is a candidate.
g '10 retention or erasure code'
rg -l --pcre2 -i "$C"'\b(?:retention|purge\w*|anonymi[sz]e\w*|pseudonymi[sz]e\w*|erasure|right_to_(?:be_forgotten|erasure)|gdpr|expireAfterSeconds|drop\s+partition|detach\s+partition)\b' "${X[@]}" .
# 11. Document numbers taken from a sequence in code (H covers column defaults).
#     A number source must be on the line: nextval(, max(…) + 1, a serial / identity / auto-increment column, @GeneratedValue.
g '11 legal numbers from a sequence'
rg -n --pcre2 -i "$C"'(?:(?:invoice|receipt|credit_?note|fiscal|bill)\w*[^\n]{0,80}(?:\bnextval\s*\(|\bmax\s*\([^)\n]*\)\s*\+\s*1\b|\b(?:serial|bigserial|auto_?increment)\b|\bgenerated\b[^\n]{0,30}\bidentity\b|@GeneratedValue\b)|\bnextval\s*\([^\n]{0,80}(?:invoice|receipt|credit_?note|fiscal))' "${X[@]}" .
g ''
exit $RC
