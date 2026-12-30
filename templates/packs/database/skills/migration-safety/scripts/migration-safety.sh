#!/usr/bin/env bash
# migration-safety.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: migration-safety.sh [root]      root defaults to the current folder; paths print relative to it
#   MAX=60   lines shown per group (0 = all); the full list of a longer group stays in the file it names
#   FILES="a.sql b.sql"   only these files
#   DIFF=1 BASE=origin/main   only files changed against BASE
#   PGV=16               Postgres version for the linter
#   DEPLOYED_REFS="sha…"   commits that were deployed (9c)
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
RUN="$(mktemp -d "${TMPDIR:-/tmp}/migration-safety.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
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

BASE="${BASE:-origin/main}"; T="$RUN"
MIGRE='(^|/)(migrations?|db/migrate|alembic/versions|db/changelog|supabase/migrations|drizzle)/'
SKIP='(^|/)(node_modules|vendor|dist|build|target|\.venv|__pycache__|tests?|specs?|__tests__|__mocks__|testdata)/|\.(md|mdx|json|snap|lock|pyc)$|\.d\.ts$|[._](test|spec)\.'
if [ -n "${FILES:-}" ]; then printf '%s\n' "$FILES" | tr ' ' '\n' > "$T/files"; else
{ if [ "${DIFF:-0}" = 1 ]; then git diff --name-only --diff-filter=AMR "$BASE"...HEAD; git ls-files --others --modified --exclude-standard
  elif git rev-parse --is-inside-work-tree >/dev/null 2>&1; then git ls-files --cached --others --exclude-standard; else rg --files .; fi; } | sort -u | rg -i "$MIGRE" | rg -v -i "$SKIP" > "$T/files"; fi
MIG_PATHS=(); while IFS= read -r f; do [ -f "$f" ] && MIG_PATHS+=("$f"); done < "$T/files"
[ ${#MIG_PATHS[@]} -gt 0 ] || { echo "no migration files in scope: every class N/A (no migration in this scope)"; exit 0; }
g '0 migration files per type'
for e in sql ts js py rb php exs cs xml yaml; do printf '%-5s %s\n' "$e" "$(rg -c -i "\.$e\$" "$T/files" || echo 0)"; done   # 0 = lane absent
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**' -g '!*.{md,mdx,json,snap,lock}'
   -g '!**/{test,tests,spec,e2e,__tests__,__mocks__,__fixtures__,testdata}/**' -g '!**/*{.,_}{test,spec}.*' -g '!**/{migrations,migration,migrate,versions}/**' -g '!**/docs/**' -g '!/ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--|--(?!\s*\+goose|\s*migrate:|\s*atlas:))')   # drops comment-only lines
awk 'FNR==1{d=(FILENAME ~ /\.down\.sql$/)} /(^|[^[:alnum:]_.])down[ \t]*\(|def[ \t]+(down|downgrade)[ \t(:]|exports\.down|-- \+goose Down|-- migrate:down/{d=1}
     /(^|[^[:alnum:]_.])up[ \t]*\(|def[ \t]+(up|upgrade|change)[ \t(:]|exports\.up|-- \+goose Up|-- migrate:up/{d=0} d{print FILENAME":"FNR}' "${MIG_PATHS[@]}" > "$T/down"
UP=(awk -F: 'FILENAME==ARGV[1]{d[$1":"$2];next} !(($1":"$2) in d)' "$T/down" -)
NEW=(python3 "$HERE/new-tables.py" "${MIG_PATHS[@]}")

# 1. Index builds: non-concurrent build / drop / reindex (1a); ORM helpers without the concurrent option (1b); CONCURRENTLY
#    in a file with no transaction opt-out (1c) and the runner settings that decide it (1d); FULLTEXT / SPATIAL (1e);
#    UNIQUE / PRIMARY KEY added as a constraint, which builds its index under the table lock (1f).
g '1a index build, drop or reindex that blocks writes'
rg -n -H -i --pcre2 '\b(create\s+(unique\s+)?index|drop\s+index|reindex\s+(index|table|schema|database))\b(?![^;\n]*\bconcurrently\b)' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | "${NEW[@]}"
g '1b the same through ORM helpers'
rg -n -H --pcre2 '\badd_(index|reference)\b(?!.*algorithm:\s*:concurrently)|\bmigrations\.AddIndex\(|\bop\.create_index\((?!.*postgresql_concurrently\s*=\s*True)|\bcreate\s+unique_index\((?!.*concurrently:\s*true)|\baddIndex\((?!.*concurrently:\s*true)|->(index|unique|fullText|spatialIndex)\(|\b\w+\.(index|unique)\(\s*[\["\x27]|\bnew\s+TableIndex\(|\bdb_index\s*=\s*True' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"
g '1c CONCURRENTLY in a file the runner wraps in a transaction'
rg -n -H -i '\bconcurrently\b' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | cut -d: -f1 | sort -u > "$T/conc"
rg -l -H -U --pcre2 'isTransactional\(\)[^{]*\{\s*return\s+false|^\s*(public\s+)?transaction\s*=\s*false|\bconfig\s*=\s*\{\s*transaction:\s*false|disable_ddl_transaction!|^\s*atomic\s*=\s*False|autocommit_block\(|@disable_ddl_transaction\s+true|\$withinTransaction\s*=\s*false|\+goose\s+NO\s+TRANSACTION|atlas:txmode\s+none' "${MIG_PATHS[@]}" | sort -u > "$T/optout"
comm -23 "$T/conc" "$T/optout"
g '1d runner transaction settings'
rg -n -H --pcre2 '\b(allOrNothing|migrationsTransactionMode|disableTransactions|transaction_per_migration|executeInTransaction)\b|\bflyway\.mixed\b|django_zero_downtime_migrations|\b(strong|online)_migrations\b|\bsafe[-_]pg[-_]migrations\b' "${X[@]}" . | "${NC[@]}"
g '1e FULLTEXT or SPATIAL index'
rg -n -H -i --pcre2 '\b(add|create)\s+(fulltext|spatial)\s+(index|key)\b' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"
g '1f UNIQUE or PRIMARY KEY built under the lock'
rg -n -H -i --pcre2 '\badd\s+(constraint\s+["\x60\w]+\s+)?(unique|primary\s+key)\b(?![^;\n]*\busing\s+index\b)' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | "${NEW[@]}"

# 2. Rewrites and copies: type change, volatile / stored / identity default, MySQL COPY-only forms, VACUUM FULL / CLUSTER (2a);
#    the same through ORM helpers (2b). On MySQL also read every ALTER TABLE for an explicit ALGORITHM= clause.
g '2a table rewrite'
rg -n -H -i --pcre2 '\balter\s+column\s+["\x60\w]+\s+(set\s+data\s+)?type\b|\bmodify\s+(column\s+)?["\x60\w]+\s+\w+|\balgorithm\s*=\s*copy\b|\bconvert\s+to\s+character\s+set\b|\bdrop\s+primary\s+key\b|\bset\s+(logged|unlogged)\b|\bvacuum\s+(\([^)]*\)\s*)?full\b|^\s*["\x60\x27]?\s*cluster\s+["\w]+|\badd\s+(column\s+)?[^;\n]*\b(default\s+\(?\s*(clock_timestamp|random|gen_random_uuid|uuid_generate_v[14]|uuidv7|timeofday|nextval)\s*\(|generated\s+always\s+as\s*\(.*\)\s*stored|generated\s+(always|by\s+default)\s+as\s+identity|(big|small)?serial\b)' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | "${NEW[@]}"
g '2b the same through ORM helpers'
rg -n -H --pcre2 '\bchange_column\b(?!_(null|default|comment))|\bmigrations\.AlterField\(|\bop\.alter_column\([^)]*\btype_\s*=|->change\(\)|\.alter\(\)|^\s*modify\s+:' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"

# 3. NOT NULL: SET NOT NULL, ADD COLUMN … NOT NULL with no default (3a); the same through ORM helpers (3b).
g '3a NOT NULL'
rg -n -H -U -i --pcre2 '\bset\s+not\s+null\b|\badd\s+(column\s+)?(if\s+not\s+exists\s+)?["\x60\w]+\s+[^,;\n]*\bnot\s+null\b(?![^,;]*\bdefault\b)' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | "${NEW[@]}"
g '3b the same through ORM helpers'
rg -n -H --pcre2 '\bchange_column_null\b[^\n]*\bfalse\b|\badd_column\b[^\n]*\bnull:\s*false\b(?![^\n]*\bdefault:)|\bop\.(add_column|alter_column)\([^\n]*\bnullable\s*=\s*False|->nullable\(false\)|\.notNullable\(\)|^\s*(add|modify)\s+:\w+[^\n]*\bnull:\s*false' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"

# 4. Breaking the running (N-1) release: rename / drop / enum-value rename (4a); a Django field whose default lives only in
#    Python (4b); Rails default changes, and the ignore step a drop needs first (4c); a column dropped and added = a lost rename (4d).
g '4a rename or drop the running release may use'
rg -n -H -i --pcre2 '\brename\s+(column\s+)?["\x60\w]+\s+to\b|\brename\s+to\b|\bdrop\s+(column|table)\b|\brename\s+value\b|\b(rename_column|rename_table|remove_column|remove_columns|remove_reference|drop_table)\b|\bmigrations\.(RenameField|RemoveField|RenameModel|DeleteModel)\(|\bop\.(drop_column|drop_table|rename_table)\(|\bnew_column_name\s*=|->(renameColumn|dropColumn|dropColumns)\(|Schema::(drop|dropIfExists|rename)\(|\.(dropColumn|renameColumn|dropTable|renameTable)\(' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"
g '4b Django default kept in Python only'
rg -n -H -U --pcre2 'migrations\.AddField\((?=(?:(?!migrations\.)[\s\S])*?\bdefault\s*=)(?!(?:(?!migrations\.)[\s\S])*?\b(db_default\s*=|null\s*=\s*True))' "${MIG_PATHS[@]}"
g '4c Rails default changes and ignored columns'
rg -n -H --pcre2 '\bchange_column_default\b' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"; rg -n --pcre2 '\b(ignored_columns|ignore_column)\b' -g '*.rb' "${X[@]}" .
g '4d column dropped and added: a lost rename'
rg -n -H -i '\bdrop\s+column\b' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | cut -d: -f1 | sort -u > "$T/dropc"
rg -n -H -i '\badd\s+column\b' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | cut -d: -f1 | sort -u | comm -12 "$T/dropc" -

# 5. Constraints validated in the statement that adds them: FK / CHECK with no NOT VALID (multi-line aware), inline REFERENCES on
#    an added column (5a); ORM helpers without deferred validation (5b).
g '5a FK or CHECK validated under the lock'
rg -n -H -U -i --pcre2 '\badd\s+(?=(constraint\s+["\x60\w]+\s+)?(foreign\s+key|check)\b)(?![^;]*\bnot\s+valid\b)|\badd[ \t]+(column[ \t]+)?(?!constraint\b|foreign\b)["\x60\w]+[ \t]+[^;\n]*\breferences\b(?![^;]*\bnot\s+valid\b)' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | "${NEW[@]}"
#    5c. NOT VALID and VALIDATE in one file the runner wraps in a transaction: the ADD's lock is held through the validation
#    (precedent 43). Read each: a new or empty table is precedent 12.
g '5c NOT VALID and VALIDATE in one file'
rg -l -i --pcre2 '\bnot\s+valid\b' "${MIG_PATHS[@]}" | sort > "$T/notvalid"; rg -l -i --pcre2 '\bvalidate\s+constraint\b' "${MIG_PATHS[@]}" | sort | comm -12 - "$T/notvalid" | comm -23 - "$T/optout"
g '5b the same through ORM helpers'
rg -n -H --pcre2 '\badd_(foreign_key|check_constraint)\b(?!.*validate:\s*false)|\badd_reference\b.*\bforeign_key:\s*true|\bop\.create_(foreign_key|check_constraint)\(|\bmigrations\.AddConstraint\(|->(foreign|constrained)\(|\.foreign\(|\bforeign_key_checks\b' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"

# 6. Files that change an existing table with no lock timeout in the file (6a); the timeout set anywhere else (6b).
g '6a table change with no lock timeout in the file'
DDL='\b(alter\s+table|create\s+(unique\s+)?index|drop\s+index|add\s+constraint|alter\s+type|drop\s+table|rename\s+to)\b|\b(add_column|add_index|change_column|remove_column|add_foreign_key|rename_column)\b|migrations\.(AddField|AlterField|RemoveField|AddIndex|AddConstraint|RenameField)\(|\bop\.(add_column|alter_column|create_index|drop_column|create_foreign_key)\(|Schema::table\(|\.alterTable\('
rg -n -H -i --pcre2 "$DDL" "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | "${NEW[@]}" 2>/dev/null | cut -d: -f1 | sort -u > "$T/ddl"
rg -n -H -i --pcre2 '\b(lock_timeout|lock_wait_timeout)\b' "${MIG_PATHS[@]}" | "${NC[@]}" | cut -d: -f1 | sort -u | comm -23 "$T/ddl" -
g '6b lock timeout set anywhere'
rg -n -H -i --pcre2 '\b(lock_timeout|lock_wait_timeout)\b|StrongMigrations\.lock_timeout|ZERO_DOWNTIME_MIGRATIONS_LOCK_TIMEOUT|SafePgMigrations' "${X[@]}" . | "${NC[@]}"
#    6c. Files that opt out of the runner's transaction: `SET LOCAL lock_timeout` is a no-op there (precedent 42), and a runner
#    may set 0 for them (read 6b). ALTER/ADD CONSTRAINT/DROP/LOCK with no session `SET lock_timeout` or `set_config('lock_timeout',
#    …)` (a CONCURRENTLY-only file is not listed); and files that rely on SET LOCAL.
g '6c no-transaction files that change a table'
comm -12 "$T/optout" "$T/ddl" | while IFS= read -r f; do rg -q -i --pcre2 '\b(alter\s+table|add\s+constraint|drop\s+table|lock\s+table|alter\s+type)\b' "$f" && ! rg -q -i --pcre2 "\bset\s+(session\s+)?lock_timeout\b|set_config\(\s*'lock_timeout'" "$f" && echo "6c no session lock_timeout: $f"; rg -q -i --pcre2 '\bset\s+local\s+lock_timeout\b' "$f" && echo "6c SET LOCAL in a non-transactional file: $f"; done

# 7. Data inside a schema migration: files with both DML and DDL (7a); how many DML lines carry a batch key (7b).
g '7a data change in a file with DDL'
rg -n -H -i --pcre2 '\b(update\s+(only\s+)?["\x60\w.${}]+(\s+(as\s+)?(?!set\b)\w+)?\s+set|insert\s+into|delete\s+from)\b|\bupdate_all\b|\bmigrations\.RunPython\(|\bDB::(update|insert|delete)\(' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}" | tee "$T/dml" | cut -d: -f1 | sort -u | comm -12 "$T/ddl" -
g '7b files whose data change carries a batch key'
rg -c -H -i --pcre2 '\b(limit|between|batch|chunk|in_batches|find_each|iterator)\b' "$T/dml"
#    7b′. Files whose DML runs batched inside a `DO $$ … LOOP … LIMIT … $$` block (the key is lines away from the DML line).
g '7b2 files batched inside a DO block'
rg -l -U -i --pcre2 'do\s+\$\$(?:(?!\$\$)[\s\S])*?\bloop\b(?:(?!\$\$)[\s\S])*?\blimit\b' "${MIG_PATHS[@]}"

# 8. Reversal: empty or raising down, RunPython / RunSQL with no reverse (8a); empty downs that carry a note: read the reason (8b);
#    destructive steps, to check for a recovery point (8c).
g '8a no way back'
rg -n -H -U --pcre2 '\bdown\s*(?=\([^)]*\)\s*(:\s*Promise<void>\s*)?\{\s*\})|\bdef\s+(down|downgrade)\b(?=\s*\([^)]*\)\s*(->\s*None\s*)?:\s*pass\b)|raise\s+ActiveRecord::IrreversibleMigration|\bexports\.down\b(?=\s*=\s*(async\s*)?(function\s*)?\([^)]*\)\s*(=>\s*)?\{\s*\})|\bfunction\s+down\b(?=\s*\(\)\s*(:\s*void\s*)?\{\s*\})|\bmigrations\.RunPython\(\s*[\w.]+\s*\)|\bmigrations\.RunSQL\((?!(?:(?!migrations\.)[\s\S])*?\breverse_sql\b)' "${MIG_PATHS[@]}"
g '8b empty down with a note'
rg -c -H -U --pcre2 '\bdown\s*(?=\([^)]*\)\s*(:\s*Promise<void>\s*)?\{\s*(//|/\*))|\bdef\s+(down|downgrade)\b(?=\s*\([^)]*\)\s*(->\s*None\s*)?:\s*#)' "${MIG_PATHS[@]}" | wc -l
g '8c destructive steps'
rg -n -H -i --pcre2 '\b(drop\s+table|drop\s+column|truncate)\b' "${MIG_PATHS[@]}" | "${NC[@]}" | "${UP[@]}"

# 9. Migrations edited after they were added: in this diff (9a); across history, most-edited first (9b).
g '9a applied file edited in this diff'
git rev-parse -q --verify "$BASE^{commit}" >/dev/null || echo "NOT-RUN (no base commit $BASE to compare with)"
git diff --name-only --diff-filter=M "$BASE"...HEAD 2>/dev/null | rg -i "$MIGRE"
g '9b edited across history'
git log --diff-filter=M --format= --name-only -- "${MIG_PATHS[@]}" | sort | uniq -c | sort -rn | head -20
# 9c. A squashed or re-rooted history hides 9b's edits. Compare each deployed ref's migrations with HEAD's, comments stripped.
#     Refs: $DEPLOYED_REFS, else git tags plus every commit-hash image tag the deploy files ever pinned (kustomize newTag, Helm
#     tag:, image: x:<sha>). Read-only: commits only, never the worktree. `history starts` near the first deploy = squashed.
g '9c edited after a deployed ref'
git log --reverse --format='9c history starts %h %cs' | head -1
PINF=$(rg -l --pcre2 '\b(?:newTag|tag|image)\s*:\s*["\x27]?(?:\S+:)?[0-9a-f]{7,40}\b' -g '*.{yml,yaml}' "${X[@]}" . | tr '\n' ' ')
REFS="${DEPLOYED_REFS:-}"; [ -n "$REFS" ] || REFS=$( { git tag; [ -n "$PINF" ] && git log -p --format= -- $PINF | tr -d "\"'" | grep -oE '^\+\s*(newTag|tag|image)\s*:\s*([^ ]*:)?[0-9a-f]{7,40}' | grep -oE '[0-9a-f]{7,40}$'; } | sort -u)
for r in $REFS; do git cat-file -e "$r^{commit}" 2>/dev/null || continue; git diff --name-only --diff-filter=M "$r" HEAD -- "${MIG_PATHS[@]}" | while IFS= read -r f; do
  cmp -s <(git show "$r:$f" | sed -E '/^[[:space:]]*(\*|\/\/|--|\/\*)/d; s#[[:space:]]//.*$##') <(git show "HEAD:$f" | sed -E '/^[[:space:]]*(\*|\/\/|--|\/\*)/d; s#[[:space:]]//.*$##') || echo "9c code differs from deployed $r: $f"; done; done | sort -u
echo "9c refs: $(printf '%s\n' $REFS | grep -c .)"

g '10 SQL linter (squawk)'
PGV="${PGV:-16}"; mkdir -p "$T/tx" "$T/notx"
python3 -I -B "$HERE/lift-sql.py" "$T" "${MIG_PATHS[@]}"
SQLF=(); for f in "${MIG_PATHS[@]}"; do case "$f" in *.sql) SQLF+=("$f");; esac; done
SQB=""; for b in node_modules/.bin/squawk "$(command -v squawk)"; do [ -x "$b" ] && { SQB="$b"; break; }; done   # installed only — an audit never downloads
[ -n "$SQB" ] || { echo "linter NOT-RUN (squawk not installed — to enable: npm i -D squawk-cli@2.66.0); the grep half still runs"; SQB=false; }
SQ=("$SQB" --pg-version="$PGV" --reporter=gcc --exclude=prefer-text-field,prefer-bigint-over-int,prefer-bigint-over-smallint,prefer-identity,prefer-robust-stmts)
[ ${#SQLF[@]} -gt 0 ] && "${SQ[@]}" "${SQLF[@]}"          # add --assume-in-transaction when this runner wraps each SQL file
ls "$T/tx"/*.sql >/dev/null 2>&1 && "${SQ[@]}" --assume-in-transaction "$T/tx"/*.sql
ls "$T/notx"/*.sql >/dev/null 2>&1 && "${SQ[@]}" "$T/notx"/*.sql
g ''
exit $RC
