# The context that decides the gates: four searches

Read once per run, before any candidate is judged ([`refute-before-report.md`](refute-before-report.md) § 2, gates 3, 4 and 7).
With no shell, open what they look for instead: compose and Terraform files, the lockfile, the pool and timeout settings, the
Kubernetes or process-manager files.

```bash
XC=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**'
    -g '!**/{test,tests,spec,e2e,__tests__,__mocks__,__fixtures__,testdata}/**' -g '!**/*{.,_}{test,spec}.*'
    -g '!*.{md,mdx,lock,snap}' -g '!**/docs/**' -g '!/ai/**' -g '!**/{locales,locale,i18n,translations}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')   # drops comment-only lines
# G1 engine (gate 3): container images, managed-DB engine, in-process SQLite
rg -n --no-heading -i --pcre2 '\bimage:\s*["\x27]?(?:[\w.-]+/)*(?:postgres|postgis|postgresql|mysql|mariadb|mongo|pgbouncer)[:@\s"\x27]|\bengine(?:_version)?\s*[=:]\s*["\x27]?(?:aurora-)?(?:postgres|mysql|mariadb)|\bimport\s+sqlite3\b|\bsqlite3\.connect\(|"(?:better-sqlite3|sqlite3)"\s*:' "${XC[@]}" .
# G2 ORM / driver version (gate 3)
rg -n --no-heading -i --pcre2 '"(?:@mikro-orm/core|@prisma/client|typeorm|sequelize|drizzle-orm|knex|mongoose|pg|mysql2|laravel/framework|doctrine/orm)"\s*:\s*"[^"]+"|^\s*["\x27]?(?:django|sqlalchemy|psycopg2?(?:-binary)?|psycopg\[\w+\])\s*[=<>~!]=?|\bgem\s+["\x27](?:rails|activerecord)["\x27]|^\s*(?:gorm\.io/gorm|github\.com/jackc/pgx/v\d)\s+v\d|\bhibernate-core\b|\bspring-boot-starter-data-jpa\b' "${XC[@]}" .
# G3 environment controls (gates 4 and 7): timeouts, pooler, isolation, connection budget
rg -n --no-heading -i --pcre2 '(?<![a-z])(?:statement|lock|idle_in_transaction_session|transaction|query)_?timeout|\bacquire(?:Connection)?Timeout|\bmax_execution_time\b|\binnodb_lock_wait_timeout\b|\bpool_mode\b|\bpgbouncer\b|\b(?:default_transaction_isolation|isolationLevel|ATOMIC_REQUESTS|CONN_MAX_AGE|DISABLE_SERVER_SIDE_CURSORS|max_connections|maxReplicas)\b' -g '!**/migrations/**' -g '!**/db/migrate/**' "${XC[@]}" . | "${NC[@]}"
# G4 deployment shape (gate 7): replicas, autoscaling, server workers, keep-alive and idle timeouts
rg -n --no-heading --pcre2 '^\s*(?:replicas|minReplicas|maxReplicas)\s*:\s*\d+|\bkind:\s*HorizontalPodAutoscaler\b|\b(?:WEB_CONCURRENCY|GUNICORN_WORKERS)\b|^\s*(?:workers|instances)\s*[=:]\s*["\x27]?(?:\d+|max)\b|\bexec_mode\s*:\s*["\x27]?cluster|\b(?:keepAliveTimeout|headersTimeout|idle_timeout_seconds|idle_timeout)\b' -g '!**/{playwright,jest,vitest,karma,cypress}.config.*' "${XC[@]}" . | "${NC[@]}"
```

A reachable database outranks the repo: `SELECT version();` and `SELECT rolname, rolconfig FROM pg_roles WHERE rolconfig IS
NOT NULL;`, or `SELECT @@version, @@transaction_isolation, @@max_execution_time;` on MySQL. No hit and no server leaves the
gate **unresolved**, never passed. A G4 hit names a replica count for *some* workload: confirm it is the one that runs the
code under review.
