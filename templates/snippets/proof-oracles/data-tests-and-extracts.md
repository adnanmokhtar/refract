# Proof oracles: data engineering, data tests, contracts, extracts and copies

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Run the project's own model, loader or query on a **scratch target**: duckdb from committed seeds, a throwaway container, a rolled-back transaction. Never a shared or production target. Family **R** is a replay, **L** late and edge data, **C** writes during a read, **M** a planted bad row a data test must catch, **T** a tool exit, **S** a static fact with both ends, **D** dry-run bytes.

- dbt: `--profiles-dir "$OUT"` with a duckdb profile, `DBT_SEND_ANONYMOUS_USAGE_STATS=False`. Airflow: `AIRFLOW_HOME="$OUT/airflow"`.
- Seed the edge: a tie at the watermark, a late row, an update after the window, a delete, a NULL key, an empty batch, a DST day.
- Compare `count(*)`, distinct keys and a row checksum exactly.
- On a per-byte warehouse state the dry-run bytes first; above the user's bound, `NOT-RUN (bound)`.

Settled questions: [`../precedents/data-engineering.md`](../precedents/data-engineering.md).

## Harnesses

- **The graph** (every dbt row): `python3 -I -B .claude/skills/incremental-load-scan/scripts/model-graph.py
  <root> --out="$RUN/graph" --configs --tests --edges` (exit 0 built, 2 blocked, 4 no dbt project;
  `--self-test` covers the parser). Re-check a fix with the same command: the candidate row is gone, or
  its effective value's source changed.
- **Offline dbt** (V540–V547, V553, V555–V557, V569): `dbt-duckdb`, `dbt seed`, `dbt build --target scratch`.
  A mutation copies the model (`create table x as select * from {{ ref }}`), inserts the planted row and
  runs `dbt test -s <model>`. No dbt: run the compiled SQL from `target/`, or the model with `ref()`
  replaced, in `python3 -c 'import duckdb'`. No duckdb: `NOT-RUN`.
- **Containers** (V547, V548, V552, V558, V560, V561, V563–V565): a throwaway Postgres or MySQL
  (`--rm`, a name the run owns, a port on 127.0.0.1) with the project's migrations, the job or query run
  from its own module; MySQL TB-3 runs once before and once after `mysql_tzinfo_to_sql`. The report says
  a container was started and that it was removed.
- **Exports and dumps** (V560–V562): the runner against the container while a writer inserts and deletes
  between pages; parse the file back with the project's own reader; compare ids as sets.
- **Dry run** (V568): `bq query --use_legacy_sql=false --dry_run` with the user's project, or `EXPLAIN`
  on Snowflake or Postgres. No credentials: `NOT-RUN (no dry-run access)`, and the static fact stands as
  `[report-flagged]`.

## Class variants

### V553. Test mutation (`data-test-scan` §1, §2, §5, §8)

- a duplicate key; a NULL key; an orphan FK; an out-of-set enum; a row outside the `where:` slice; an empty table; a warn-level key test
- pass: red with exit ≠ 0 (an advisory warn test is the control, § 3)

### V554. CI executes the tests (`data-test-scan` §3)

- **Proof**: on a branch, a failing test makes the CI command exit non-zero and the job red
- `dbt run` only; a selector that leaves out tests or sources; `|| true`; `continue-on-error`; a GX checkpoint never called
- pass: the job is red on the planted failure

### V555. Freshness fires (`data-test-scan` §4)

- **Proof**: a source `loaded_at` older than the SLA makes `dbt source freshness` error, not warn
- `warn_after` only; no `loaded_at_field`; an inherited config
- pass: error, not warn (`freshness: null` on a static seed is the control)

### V556. Empty batch fails (`data-test-scan` §7)

- **Proof**: an empty source batch makes the run or the row-count check fail
- an empty source; an empty partition; a loader that ignores affected rows
- pass: the run or check fails

### V557. Contract build (`contract-diff` §1–§3)

- **Proof**: dropping, renaming or narrowing a contracted column fails `dbt build` (contract preflight) or `datacontract breaking` exits 1; a `SELECT *` model fails the contract on an additive upstream column
- nullability tightened
- pass: the build or `datacontract breaking` fails before the fix; versioned after (a pre-release model is the control)

### V558. Migration vs readers (`contract-diff` §4)

- **Proof**: with the migration on a scratch DB, every reader that names the column fails before the fix and passes after
- every reader kind: dbt `sources:`, CDC include list, export mapper, extract, raw SQL in app code
- pass: zero references to the old name after the fix (sqlglot walk)

### V559. Graph equality (`lineage-trace` §1, §2)

- **Proof**: the graph's edges per model equal the relation mentions in its compiled SQL (sqlglot `exp.Table` walk or `dbt ls`)
- raw `schema.table` in `from`/`join`; a macro-resolved relation; a CTE name
- pass: edges = mentions (a CTE and `{{ this }}` are the controls, § 24)

### V560. Paged extract under writes (`extract-scan` §1)

- **Proof**: rows inserted and deleted between pages: the exported id set equals a snapshot taken at the start, with no duplicate
- inserts at the head (newest-first); deletes behind the cursor; ties on the sort column
- pass: as the proof (keyset on `(created_at, id)` compared in SQL is the control, § 30)

### V561. Dump under writes (`extract-scan` §2)

- parent then child inserted after the parent table was dumped; deletes during the dump
- pass: restore with FKs on succeeds (a quiescent source is the control)

### V562. Export round trip (`extract-scan` §3, §4)

- **Proof**: instants keep their offset, decimals stay exact, ids and phones keep leading zeros and every digit; a failed run publishes no file and a capped run says so
- an instant near midnight in a non-UTC zone; `0.1 + 0.2`; a 17-digit id; a leading-zero phone; a failure mid-file; a row count above the cap
- pass: exact values, no partial file published, the cap refuses (§ 39)

### V565. Erase and scan (`pii-copy-scan` §2, §5)

- **Proof**: erase a seeded subject, then search every copy for its values
- rollups with identifiers; dbt snapshots (SCD2 history); refreshed materialized views; stored export files; landing tables
- pass: no value of the subject remains (backups beyond use are the control, § 32)

### V566. Classification join (`pii-copy-scan` §1, §6)

- **Proof**: every PII column in an analytical model, rollup, snapshot or export mapper carries a classification
- dbt `meta`, `policy_tags`, Snowflake tags, masking policies; `persist_docs`; a policy whose return type differs from the column
- pass: every PII column classified; a low-privilege role reads masked values

### V567. Lower-env scan (`pii-copy-scan` §3, §4)

- **Proof**: 10k common emails hashed with the repo's function find zero join hits in a shared copy; a lower-environment sample holds no production identifier
- unsalted `sha256(email)`; `md5(lower(email))`; a production dump restored into staging
- pass: as the proof (a keyed HMAC is the control, § 31)

### V568. Dry-run bytes (`warehouse-scan-audit` §1–§4)

- **Proof**: `bq query --dry_run` / `EXPLAIN` bytes before and after the predicate, `incremental_predicates` or materialization fix
- a function-wrapped partition column; a merge with no target bound; a `table` fact rebuilt daily; a view chain read three times
- pass: bytes drop by the predicate's share; `require_partition_filter=true` makes an unfiltered reader fail (a small table is the control, § 35)

### V569. Offline grain probe (`grain-probe` §1–§3)

- **Proof**: on the duckdb build, on the warehouse only after a dry-run bound: rows, distinct key, NULL key; per join key the right side's duplicates; Type 2 overlaps, gaps and current rows per natural key
- pass: zero duplicates, zero NULL keys, zero overlaps and gaps (a calendar spine cross join is the control)
