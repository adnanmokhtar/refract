#!/usr/bin/env bash
# connection-config-scan.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: connection-config-scan.sh [root]      root defaults to the current folder; paths print relative to it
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
RUN="$(mktemp -d "${TMPDIR:-/tmp}/connection-config-scan.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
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

X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/.next/**'
   -g '!**/generated/**' -g '!**/temp/**' -g '!*.{md,mdx,json,lock,snap,map,svg,txt,csv}' -g '!**/*.min.*' -g '!**/docs/**' -g '!/ai/**'
   -g '!**/{test,tests,spec,e2e,__tests__,__mocks__,mocks,__snapshots__,fixtures,__fixtures__,testdata,seeds,seeders,factories}/**'
   -g '!**/*{.,_,-}{test,spec,e2e-spec,mock,stories,test-data}.*' -g '!**/test_*.py' -g '!**/conftest.py'
   -g '!**/migrations/**' -g '!**/db/migrate/**' -g '!**/{locales,locale,i18n,translations}/**')
XC=(--hidden -g '!.git/**' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.venv/**' -g '!**/.next/**'
    -g '!*.{md,mdx,lock,snap,map,svg,csv}' -g '!**/{package-lock,composer,npm-shrinkwrap}.json' -g '!**/pnpm-lock.yaml' -g '!**/docs/**' -g '!/ai/**'
    -g '!**/{test,tests,spec,e2e,__tests__,__mocks__,mocks,__snapshots__,fixtures,__fixtures__,testdata}/**' -g '!**/*{.,_,-}{test,spec,e2e-spec,mock}.*'
    -g '!**/{locales,locale,i18n,translations}/**' -g '!**/migrations/**' -g '!**/db/migrate/**')
NC=(rg -v --pcre2 '^[^:]+[:-]\d+[:-]\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--|--\s)')   # drops comment-only lines
DL='@mikro-orm|typeorm|@prisma/|\bsequelize\b|drizzle-orm|\bknex\b|mongoose|from\s+["\x27](pg|mysql2|postgres|mariadb)["\x27]|require\(["\x27](pg|mysql2)["\x27]\)|django\.db|sqlalchemy|ActiveRecord|Illuminate\\Database|jakarta\.persistence|gorm\.io|database/sql|Microsoft\.EntityFrameworkCore|Npgsql|Ecto\.'
g '0 files per language'
for t in js ts py go java kotlin ruby php cs elixir; do printf '%s=%s ' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l | tr -d ' ')"; done; echo   # 0 = lane absent

# 1. 1a a database client or pool built inside a block (indented: per call, per request, per tenant); 1b request-pinned connections.
g '1a client or pool built inside a block'
rg -n --pcre2 '^\s+.*(\bnew\s+(PrismaClient|Pool|Client|Sequelize|DataSource|MongoClient|Knex)\s*\(|\bknex\(\s*\{|\b(mysql2?|mariadb)\.create(Pool|Connection)\(|\bMikroORM\.init\(|\bcreate_(async_)?engine\(|\b(psycopg2?|asyncpg|pymysql|MySQLdb|sqlite3)\.(connect|create_pool)\(|\b(sql|gorm|pgxpool|pgx)\.(Open|Connect|ConnectConfig|NewWithConfig)\(|\bPG\.connect\(|\bMysql2::Client\.new\(|\bnew\s+PDO\(|\bDriverManager\.getConnection\(|\bestablish_connection\b)' "${X[@]}" . | "${NC[@]}"
g '1b connection pinned to a request'
rg -n --pcre2 'open-in-view|\bCONN_MAX_AGE\b|\bCONN_HEALTH_CHECKS\b' "${XC[@]}" .
# 2. The budget's terms. 2a pool knobs (config + code); 2b pool objects in data-layer files; 2c deploy multipliers (replicas,
#    HPA / KEDA maxima, workers, threads, Jobs); 2d concurrency in code; 2e the server ceiling and pooler budget; 2f every file
#    that hands a database URL to a process (each is a connecting process class).
g '2a pool settings'
rg -n --pcre2 '\bconnection_limit=\d+|\bpool_?[sS]ize\b|\bpoolSize\b|\bmax_?[pP]ool_?[sS]ize\b|\bmaximumPoolSize\b|\bmax_overflow\b|\bconnectionLimit\b|SetMaxOpenConns\(|\bMax(imum)? Pool Size\b|\b[A-Z_]*POOL_(MAX|SIZE|MIN)\b|\bDB_POOL\w*|\bpool\s*:\s*\d+|\b(max_size|min_size)\b' "${XC[@]}" . | "${NC[@]}"
g '2b pool objects in data-layer files'
rg -l0 --pcre2 "${DL}" "${X[@]}" . | xargs -0 -r rg -n --pcre2 '\bpool\s*[:=]\s*\{|\bmax\s*:\s*\d+\s*[,}]' | "${NC[@]}"
MUL='^\s*(replicas|minReplicas|maxReplicas|minReplicaCount|maxReplicaCount|desired_count|desiredCount|max_capacity|maxCapacity|replica_count|parallelism|reservedConcurrency|provisionedConcurrency|maxInstances|max_instances|instances|exec_mode|workers|threads|concurrency|worker_concurrency|scale|maxSurge)\s*[:=]|--(workers|concurrency|threads|scale)[ =]+\S|^\s*(workers|threads)\s+\S|\bpm\.max_children\b|\bkind:\s*(HorizontalPodAutoscaler|ScaledObject|Deployment|StatefulSet|CronJob|Job)\b|\b[A-Z]+_(CONCURRENCY|WORKERS|THREADS)\b'
g '2c replicas, workers, jobs'
rg -n --pcre2 "${MUL}" -g '*.{yml,yaml,toml,tf,hcl,ini,conf,cfg,properties}' -g 'Procfile*' -g 'Dockerfile*' -g '.env*' -g 'ecosystem.config.*' -g '*gunicorn*.py' -g 'puma.rb' "${XC[@]}" . | "${NC[@]}"
g '2d concurrency in code'
rg -n --pcre2 '\b[A-Z]+_(CONCURRENCY|WORKERS|THREADS)\b|\bconcurrency\s*:\s*[\w.]+|\bcluster\.fork\(|\bworker_concurrency\b|\bWEB_CONCURRENCY\b' "${X[@]}" . | "${NC[@]}"
g '2e server limit and pooler budget'
rg -n --pcre2 '\bmax_connections\b|\bsuperuser_reserved_connections\b|\breserved_connections\b|\bmax_wal_senders\b|\bdefault_pool_size\b|\bmax_client_conn\b|\bmax_db_connections\b|\breserve_pool_size\b|\bmax_user_connections\b' "${XC[@]}" .   # no NC: a manifest comment often states the managed ceiling — cite it as `stated`
g '2f files that hand out a database URL'
rg -l --pcre2 '\b(DATABASE_URL|DB_HOST|DB_URL|POSTGRES_(HOST|URL|DSN)|PGHOST|MYSQL_(HOST|URL|DSN)|SPRING_DATASOURCE_URL|ConnectionStrings__\w+|DATA_SOURCE_(NAME|URI)|\w*DB_DSN)\b|\bdatasourceSecret\s*:|postgres[-_]exporter|mysqld?[-_]exporter|pgbouncer[-_]exporter' -g '*.{yml,yaml,toml,tf,hcl,ini,conf,env,sh}' -g 'Dockerfile*' -g 'Procfile*' -g '.env*' "${XC[@]}" .   # exporters and sidecars connect too
# 3. 3a a pooler and its mode; 3b session-scoped features in code; 3c a direct URL kept for migrations.
g '3a pooler and its mode'
rg -n -i --pcre2 '\bpool_mode\b|\bpgbouncer\b|[:@]6543\b|pooler\.supabase|-pooler\.|\bodyssey\b|\bpgcat\b|\bsupavisor\b|rds[-_ ]?proxy|aws_db_proxy|\bmax_prepared_statements\b|\bproxysql\b' "${XC[@]}" . | "${NC[@]}"
g '3b session features in code'
rg -n --pcre2 '["\x27\x60]\s*SET\s+(?!LOCAL\b|TRANSACTION\b|CONSTRAINTS\b)(SESSION\s+)?\w+\s*(=|TO\b)|set_config\([^)]*,\s*(false|FALSE)\s*\)|["\x27\x60]\s*LISTEN\s+\w|pg_(try_)?advisory_lock\(|\bWITH\s+HOLD\b|CREATE\s+TEMP(ORARY)?\s+TABLE\b(?![^;\n]*ON\s+COMMIT\s+DROP)|["\x27\x60]\s*PREPARE\s+\w+|\bDISABLE_SERVER_SIDE_CURSORS\b|\bprepare\s*:\s*false\b|\bstatement_cache_size\b|\bprepareThreshold\b' "${X[@]}" . | "${NC[@]}"
g '3c direct URL for migrations'
rg -n --pcre2 '\bdirectUrl\b|\bDIRECT_(DATABASE_)?URL\b|\bMIGRAT\w*_DATABASE_URL\b' "${XC[@]}" . | "${NC[@]}"
# 4. Serverless: function manifests and handler entry points (each one a pool per instance).
g '4a serverless manifests'
rg --files "${XC[@]}" . | rg '(^|/)(serverless\.ya?ml|vercel\.json|netlify\.toml|template\.ya?ml|samconfig\.toml|wrangler\.toml)$'
g '4b serverless handlers'
rg -n --pcre2 '\bexports\.handler\b|\bexport\s+(const|async\s+function)\s+handler\b|\bdef\s+lambda_handler\b|@vercel/functions|from\s+["\x27]aws-lambda["\x27]|@netlify/functions|\battachDatabasePool\(|\bruntime\s*=\s*["\x27]edge["\x27]' "${X[@]}" . | "${NC[@]}"
# 5. Statement timeout evidence (5a: config and code; 5b: role-level SET anywhere, migrations included).
NDB=(rg -v -i --pcre2 '^[^:]*(redis|valkey|cache|queue|bull|kafka|s3|storage|object-store|smtp|mail)[^/:]*:|\b(redis|valkey|ioredis|S3_|s3Client|SMTP_|HTTP_|bull)\w*')   # drop cache, queue, object-store and HTTP clients
g '5a statement timeout'
rg -n -i --pcre2 'statement_?timeout|query_?timeout|\bmax_execution_time\b|\bsocketTimeout\b|\bcommand_?timeout\b|\bQueryTimeout\b|\bquery\.timeout\b|\bdefault-timeout\b|options=-c\b' "${XC[@]}" . | "${NC[@]}" | "${NDB[@]}"
g '5b timeouts set on a role'
rg -n -i --pcre2 '\bALTER\s+(ROLE|USER|DATABASE)\s+\S+\s+SET\s+(statement_timeout|lock_timeout|idle_in_transaction_session_timeout|transaction_timeout)\b' --hidden -g '!**/node_modules/**' -g '!*.md' .
# 6. Idle-in-transaction, transaction and lock timeouts for application sessions; pooler and ORM transaction timeouts.
g '6 idle-in-transaction, transaction, lock timeouts'
rg -n -i --pcre2 'idle_?in_?transaction_?session_?timeout|(?<!session_)transaction_?timeout|lock_?timeout|\binnodb_lock_wait_timeout\b|\block_wait_timeout\b|\bidle_transaction_timeout\b|\btransactionLifetimeLimitSeconds\b|\bmaxWait\b' "${XC[@]}" . | "${NC[@]}"
# 7. Acquire timeout, lifetime, idle and validation settings.
# 6b. One row per file that builds a client, with each limit on its own: one limit never stands for another, and one client's
#     never covers the next. "no" everywhere (this file, the role, the server, the pooler: 5b, 6) is the finding, on this line.
g '6b each client, each limit: set in its own file?'
BUILD='\bnew\s+(?:PrismaClient|Pool|Client|Sequelize|DataSource|MongoClient|Knex)\s*\(|\bknex\(\s*\{|\bcreatePool\w*\(|\bcreateConnection\(|\bdrizzle\(|\bpostgres\(\s*[\w.\x22\x27]|\bMikroORM\.init\(|\bdefineConfig\(\s*\{(?=[^\n]*$)|\bTypeOrmModule\.forRoot|\bMikroOrmModule\.forRoot|\bcreate_(?:async_)?engine\(|\b(?:psycopg2?|asyncpg|pymysql)\.(?:connect|create_pool)\(|\bConnectionPool\(|^\s*DATABASES\s*=|\bsql\.Open\(|\bgorm\.Open\(|\bpgxpool\.New|\bnew\s+Hikari\w+\(|^\s*datasource\s*:|\bspring\.datasource\.url|\bUse(?:Npgsql|SqlServer|MySql)\(|\badapter:\s*(?:postgresql|mysql2)|^\s*datasource\s+\w+\s*\{'
has() { if rg -v '^\s*(//|#|\*|/\*)' "$1" | rg -q -i --pcre2 "$2"; then printf 'yes'; else printf 'no'; fi; }
rg -n --no-heading --pcre2 "$BUILD" "${XC[@]}" . | "${NC[@]}" | grep -vE '^(\./)?(.*/)?scripts/' | sort -t: -k1,1 -u | while IFS=: read -r f l _; do
  rg -q --pcre2 "${DL}|postgres|mysql|DATABASE" "$f" || continue
  printf '%s:%s  statement=%s lock=%s idle-in-transaction=%s acquire=%s\n' "$f" "$l" "$(has "$f" 'statement_?timeout|max_execution_time|query_?timeout|command_?timeout')" "$(has "$f" '(?<!tion_)lock_?(wait_?)?timeout')" "$(has "$f" 'idle_?in_?transaction|(?<!session_)transaction_?timeout')" "$(has "$f" 'connectionTimeout|acquire\w*Timeout|pool_?timeout|checkout_?timeout')"
done
g '7 acquire timeout, lifetime, validation'
rg -n --pcre2 '\bconnectionTimeoutMillis\b|\bacquireConnectionTimeout\b|\bacquireTimeoutMillis\b|\bacquire\s*:\s*\d|\bconnectionTimeout\b|\bpool_timeout\b|\bpool_pre_ping\b|\bpool_recycle\b|\bmaxLifetime\b|\bmax_lifetime\b|\bidleTimeoutMillis\b|\bSetConnMaxLifetime\b|\bSetConnMaxIdleTime\b|\bSetMaxIdleConns\b|\bvalidationQuery\b|\btestOnBorrow\b|\breapIntervalMillis\b|\bcheckout_timeout\b|\bwait_timeout\b|Connection (Idle )?Lifetime|\bconnect_?[tT]imeout\b|\bkeepAlive\b|\bkeepalives\b' "${XC[@]}" . | "${NC[@]}" | "${NDB[@]}"
# 8. 8a replica routing config; 8b reads sent to a replica explicitly; 8c lag awareness.
g '8a replica config'
rg -n --pcre2 '\breplicas\s*:\s*\[|\bpreferReadReplicas\b|\breadReplicas\b|\bread_?replica\w*|\bREPLICA_\w*URL\b|\b\w*READ(ER)?_\w*URL\b|\breplication\s*:\s*\{|\bslaves\s*:|connected_to\(role:\s*:reading|\bconnects_to\b|\bdatabase_selector\b|\bdb_for_read\b|\bDATABASE_ROUTERS\b|\bdbresolver\b|\bAbstractRoutingDataSource\b|\breader_?[eE]ndpoint\b|\$replica\(|\bwithReplicas\b|["\x27]sticky["\x27]\s*=>' "${XC[@]}" . | "${NC[@]}"
g '8b reads sent to a replica'
rg -n --pcre2 '\bconnectionType\s*:\s*["\x27]read|getConnection\(\s*["\x27]read|connected_to\(role:\s*:reading|\.using\(\s*["\x27](replica|read)\w*|\$replica\(|Clauses\(dbresolver\.Read\)|@Transactional\(\s*readOnly\s*=\s*true' "${X[@]}" . | "${NC[@]}"
g '8c lag awareness'
rg -n -i --pcre2 '\bReplicaLag\b|\breplay_lag\b|pg_last_xact_replay_timestamp|\breplay_lsn\b|Seconds_Behind_(Master|Source)|\breplication_?lag\b|\breplica_?lag\b|\bmax_replication_lag\b' "${XC[@]}" . | "${NC[@]}"
# 9. Checkouts that can leak: 9a JS/TS data-layer files that check out a client or query runner and never release; 9b Go rows
#    without a deferred Close; 9c Python connections or cursors assigned outside `with`; 9d JDBC resources outside try-with-resources.
g '9a checked out, never released, JS/TS'
rg -l0 --pcre2 "${DL}" -t js -t ts "${X[@]}" . | xargs -0 -r rg -l0 --pcre2 '\bawait\s+\w+\.connect\(\s*\)|\bcreateQueryRunner\(' | xargs -0 -r rg --files-without-match --pcre2 '\.release\(\s*\)'
g '9b Go rows not closed'
rg -n -U --pcre2 'rows,\s*err\s*:?=\s*\w+\.Query(Context)?\([^\n]*\n(?:(?![^\n]*defer\s+rows\.Close)[^\n]*\n){0,8}?\s*for\s+rows\.Next\(\)' -t go "${X[@]}" .
g '9c Python connection outside with'
rg -n --pcre2 '^\s*\w+\s*=\s*([\w.]+\.)?(connect|cursor|raw_connection)\(\s*\)\s*$' -t py "${X[@]}" .
g '9d JDBC outside try-with-resources'
rg -n --pcre2 '^\s*(Connection|Statement|PreparedStatement|ResultSet)\s+\w+\s*=\s*[\w.]+\.(getConnection|createStatement|prepareStatement|executeQuery)\(' -t java -t kotlin "${X[@]}" .
g ''
exit $RC
