# database pack — changelog

Release history for `templates/packs/database/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

## 2.8.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 2.8.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 34,791 words before, 24,114 now.

- Added: `skills/n-plus-one-scan/references/graphql-ecto`.
- Rewritten: `STACK`, `_essentials`, `_topics`, `agents/database-optimizer`, `agents/query-optimizer`, `agents/schema-architect`, `agents/schema-reviewer`, `ai-patterns/connection-pooling`, `ai-patterns/data-retention-pii`, `ai-patterns/full-text-search`, `ai-patterns/indexing-strategy`, `ai-patterns/migrations`, `ai-patterns/read-replicas`, `ai-patterns/table-partitioning`, `ai-patterns/transaction-isolation`, `commands/add-migration`, `commands/db-audit`, `commands/db-fix`, `commands/migration-review`, `commands/optimize-query`, `lenses/query`, `references/mongodb`, `references/mysql`, `references/postgres`, `rules/database-principles`, `skills/connection-config-scan`, `skills/connection-config-scan/references/live-lane`, `skills/index-coverage-scan`, `skills/index-coverage-scan/references/live-lane`, `skills/migration-rehearsal`, `skills/migration-rehearsal/references/mysql`, `skills/migration-rehearsal/references/postgres`, `skills/migration-safety`, `skills/migration-safety/references/mysql-ddl`, `skills/migration-safety/references/postgres-ddl`, `skills/n-plus-one-scan`, `skills/n-plus-one-scan/references/django`, `skills/n-plus-one-scan/references/ef-core`, `skills/n-plus-one-scan/references/engines`, `skills/n-plus-one-scan/references/go`, `skills/n-plus-one-scan/references/laravel`, `skills/n-plus-one-scan/references/mikro-orm`, `skills/n-plus-one-scan/references/mongoose`, `skills/n-plus-one-scan/references/prisma`, `skills/n-plus-one-scan/references/rails`, `skills/n-plus-one-scan/references/sequelize`, `skills/n-plus-one-scan/references/spring-jpa`, `skills/n-plus-one-scan/references/sql-node`, `skills/n-plus-one-scan/references/sqlalchemy`, `skills/n-plus-one-scan/references/typeorm`, `skills/query-shape-scan`, `skills/schema-consistency-audit`, `skills/schema-diff`, `skills/schema-integrity-scan`, `skills/schema-integrity-scan/references/live-lane`, `skills/transaction-scan`, `skills/transaction-scan/references/live-lane`.
- Removed, their content is on the page that already said it: `skills/n-plus-one-scan/references/ecto`, `skills/n-plus-one-scan/references/graphql`.

## 2.7.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `agents/database-optimizer`, `agents/schema-architect`, `agents/schema-reviewer`, `ai-patterns/data-retention-pii`, `ai-patterns/read-replicas`, `ai-patterns/table-partitioning`, `commands/db-audit`, `skills/index-coverage-scan`, `skills/index-coverage-scan/scripts/index-facts.py`, `skills/migration-rehearsal/references/mysql`, `skills/n-plus-one-scan/references/django`, `skills/n-plus-one-scan/references/ef-core`, `skills/n-plus-one-scan/references/engines`, `skills/n-plus-one-scan/references/go`, `skills/n-plus-one-scan/references/sequelize`, `skills/n-plus-one-scan/references/sql-node`, `skills/schema-consistency-audit`, `skills/schema-consistency-audit/scripts/schema-profile.py`, `skills/schema-diff`, `skills/schema-integrity-scan/scripts/schema-facts.py`.

## 2.7.0 — 2026-12-23

- **`/db-audit` walks the tables and the connection setup first.** The page holds every question, grouped by kind of file. About 60 files or fewer: one reader, no helpers. More: scripts first, then the files are split among at most four. Its coverage line names every question as found, looked or not run.
- **Classes the old method skipped, asked in any engine:** a reference column with no foreign key (now also `*_by`, `*_uuid` and other id-typed columns); a value the code treats as unique with no unique constraint, found from the lookups that expect one row; an instant with no time zone, whatever the column's name; a client that sets some timeouts and not the idle-in-transaction one, printed per client and per limit; a statement inside a transaction that runs on the pool or the global client. A read sent to the primary on purpose after a write is named as safe.
- **Detectors:** each `SKILL.md` is one page that also works with no shell. The search blocks moved unchanged into `scripts/<skill>.sh`, which prints labelled groups and `NOT-RUN` for a lane it could not run. ORM and engine facts are one sheet per stack, in `n-plus-one-scan/references/`.
- **Descriptions** open with the asks a person types.
- **Corrected:** a plain Postgres `CREATE INDEX` blocks writes, not reads; InnoDB creates the index a foreign key needs; most `ALTER`s on current MySQL do not rewrite the table; `gen_random_uuid()` is v4; `EXPLAIN ANALYZE` counters on MySQL are per loop; money cites `THR-MONEY`.
- **Schema profile** reads SQL, Prisma, Django and Rails schemas, not only MikroORM, and no search reads the `.claude` folder.
- **Removed:** `_examples/` (19 copies of live files). Every `fallback:` names the live source.

## 2.6.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.
- **askPolicy, review round.** Mid-run technical stops in this pack (a first-of-its-kind shape, a gap-count halt, a name collision, an undetectable field) now follow the policy: asked under `technical: ask`, decided from the documented default and listed under `technical: decide`; a § 6 item (data deleted, production, money, a live migration, a one-way door, a target that may be production) is asked under any policy.

## 2.5.0 — 2026-12-21

- **Reviewers end with their findings object under a run record:** `@schema-reviewer`: each one's own `## Output` now says that a brief naming a `run_id` (a `/task` card) is answered with one `refract/findings/v1` object last in the final message (lens `schema`), and the `_examples/` fallback carries the same clause. A brief that forgot to ask for it used to get markdown, which `persist-review.sh` ignored in silence and the card's check then refused as "no stamp"; now the hook records "returned no findings object — dispatch it again".

## 2.4.3 — 2026-12-20

- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.
- **Fallbacks carry the source's `tools:` and `description:`:** the `_examples/` copy of each agent — installed verbatim when extraction has no signal — had no `tools:` line (so the installed agent held every tool, Write and Edit included) or an older description. Both lines now equal the source's, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails a fallback whose `tools:` or `description:` differs from its source.

## 2.4.2 — 2026-12-10

- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.4.1 — 2026-11-28

**`schema-consistency-audit`: a missing schema convention goes where it can be chosen.**
- **Under `/polish`,** no conventions source is not a halt. The skill returns S2's name
  profile, and `/polish` step 4.5 puts the choice on a decision card (`templates/snippets/decide-before-change.md` § 10).
- **Under `/db-audit`,** the Conventions row stays `blocked (no conventions file)`.
- **Sources:** `ai/schema-conventions.md` and `ai/conventions.md`, the person's decisions, win
  over the `§ Schema conventions` setup now measures. S1 reads them first. A `split` axis there
  is undeclared, and an axis known only from that section renames nothing until the person
  confirms it.
- **Grandfathering** binds from the person's file, its ADR or a `binds from:` line (`/polish`
  writes it from the card), never from the measured section, which every setup run rewrites.

## 2.4.0 — 2026-11-27

**Decide before you change** (`templates/snippets/decide-before-change.md`).
- **`/db-fix`:** a stop that is a choice is put as a decision card. That covers an index without a
  measured `WORTH IT` verdict, a migration on a populated table that a rewrite could avoid,
  denormalisation, a materialised view, partitioning, a cache and a pool value.
  - **The card shows** the measured cost and the options: the rewrite or existing index first,
    the bigger move, and leaving it unless the finding is a security, data-loss or correctness
    defect.
  - **An index with a measured `WORTH IT` verdict** is put as the change, as before.
  - **The pick is stored** in `ai/dynamic/decisions-pending.md` under the card's key, so it
    outlives the report; the closure-table row cites it (`awaiting decision` until it comes).
  - **The cost** includes the lock budget and the backfill time.
  - **The ADR:** the card's options become its alternatives.
- **`/optimize-query`:** its questions (denormalisation, a view, a rarely-called
  query) are asked with a card. An index fix needs none: its measured worth-it verdict is the
  index's cost-benefit. `NOT WORTH IT` recommends leaving it; `UNJUSTIFIED` recommends measuring
  first. Its cards go to `ai/dynamic/decisions-pending.md`.

## 2.3.0 — 2026-10-18

- **`schema-map.py --lane=laravel`** (self-test 39/39): reads Blueprint `Schema::create/table/drop/rename`, every `$table->` type and modifier, `foreignId()->constrained()` (inferred targets counted), on-delete/update helpers, softDeletes, timestamps, morphs, `DB::statement` SQL and a `schema:dump`; enums become a CHECK like the snapshot lane. Chosen automatically when there is no snapshot and the `.php` migrations call `Schema::`.

## 2.2.0 — 2026-10-15

**`schema-map.py` and ~60 detector fixes from a read-only audit of a real NestJS + React monorepo.**

- **New `index-coverage-scan/scripts/schema-map.py`** (stdlib, read-only git, `--self-test` 23/23). Snapshot lane: reads MikroORM's committed `.snapshot-*.json`, finds its horizon (git and content), replays only later migrations with `${this.x}`/module-list names resolved and loops unrolled. DDL lane: every migration's `up()` with names resolved. `--entities`: entity-vs-schema for schema-diff's new static mode. Wired into index-coverage H0/H, schema-integrity H0/H, query-shape 4e′, schema-diff S2, db-audit C4b and schema-consistency S2. On that repo the DDL-text parsers had reported 86 stale FK rows and a converted column as float; the map gives 291 tables / 124 FKs / 976 indexes and 0 uncovered FKs.
- `db-audit` C5 recognises project query counters (`countQueries(`, `expectNoNPlusOne(`).
- index-coverage: `drop constraint`/`drop table` honoured, FK columns compared as sets, `WHERE fk IS NOT NULL` partials cover, `PARTIAL-CANDIDATE`/`UNKNOWN` rows, INCLUDE columns; §4 21→2; 2c needs query context (109→18); new 1c scalar uuid references.
- schema-integrity IR1–IR10: composite FK coverage, ON DELETE after a composite key, nested expression uniques, PII names with prefixes, exact external-id tags, `upsert(` in grep 3, new 9b hand-rolled soft-delete reads, grep 11 needs a sequence context; §1 prints summaries (546→279).
- n-plus-one: 0b anchored to ORM decorators; receiver noise dropped in 1a/5a/6a; new 2c await-in-loop over data-layer files; new 3b any-callee `Promise.all(xs.map)`.
- query-shape: 1b aggregate lookahead before the select list (117→11); new 1g persistence-wrapper calls with no limit; grep 2 sees both OFFSET kernels; 4a SQL context only; 6a `-U`; 6b `EXACT_COUNT`.
- migration-safety: 3a `-U`; new 5c NOT VALID + VALIDATE in one transaction; 7a aliased/templated UPDATE; 7b′ DO-loop batching; NEW filter ignores ON DELETE/UPDATE; new 6c opt-out files without a session lock_timeout; new 9c squashed-history check per deployed ref.
- transaction-scan: 8b writes to a per-run `mktemp -d` (the fixed `${TMPDIR}/tx-rmw.txt` side effect is gone); the 40-line window stops at the opener's closing brace; 0b function-typed parameters; 6b split config/code; 9a qualified `"t"."c" + 1`.
- connection-config: 2e reads YAML comments; 2f DSN-secret clients; budget template rows for exporters and terminating rollout pods; Redis/S3 timeouts filtered.
- schema-consistency-audit accepts `ai/conventions.md` § Persistence, falls back to `.claude/codebase-profile.md`, has a runnable pre-flight and writes decisions to the run folder under /db-audit.
- Precedents `data.md` § 41–43 (`~~*` not leakproof under RLS; `SET LOCAL` outside a transaction; NOT VALID + VALIDATE in one transaction).

## 2.1.2 — 2026-10-14

**`transaction-scan` §2 names the outbox-writer case's owner.** An outbox row written outside the caller's transaction (a second connection, a repository not taken from the transaction's handle) is distributed-systems `dual-write-scan` §1's "outbox misused" when that pack is installed. §2 lists the same `file:line` as corroboration, deduped, and reports it itself without that pack. `governance/ownership.json` row `dual-write` records the split.

**`connection-config-scan` §8 names the cross-process read-after-write.** A job, consumer or webhook handler enqueued after a write and reading the row on a replica can run before replay reaches it (distributed-systems eval IR-4; event-contract-scan §10 owns projection lag, this § the replica).

## 2.1.1 — 2026-10-10

**rg-glob-order: `transaction-scan` grep 6b puts `-g '*.{yml,yaml,properties}'` before `"${X[@]}"`.** ripgrep's last matching glob wins, so an `application.yml` or `.properties` file directly inside `node_modules/`, `vendor/`, `tests/`, `migrations/` or `fixtures/` was re-included. Measured 2026-10-10 on rg 15.2.0: `slow-marketplace` prints 33 lines before and after. On a copy with planted files in those trees the total drops from 43 to 33.

## 2.1.0 — 2026-10-05

**schema-diff gains a stored-snapshot baseline (architecture proposal §7, Phase 5).**

`skills/schema-diff/SKILL.md` gains `## Baseline registration`: kind `schema`, `--compare=file`. The command emits the schema the code declares with no database in reach (`prisma migrate diff --from-empty --to-schema-datamodel`, offline `alembic upgrade head --sql`). It is compared with a **stored** snapshot, never the live DB (proposal [COV §6]). Cadence `pr`, captured at P5, gate G14 (quick kind). An intended schema change is declared by an acceptance criterion's `changes_baseline`. `_examples/schema-diff.md` is recopied from the source.

## 2.0.0 — 2026-10-02

**The pack could judge a running database, and little else.** `/db-audit` had seven checks; four
needed a reachable database with 30 days of statistics, and two were prose naming one ORM. N+1,
unbounded reads, transactions held across I/O, pool sizing, timeouts and migration safety were
checked by nothing, and five ai-patterns defined "Detectors" that no command ran. On a repo with no
database in reach, a run that never looked printed the same as a run that looked and found nothing.

- **Seven detector skills**, each one runnable pre-flight script with ORM lanes, BAD/GOOD per class,
  a read-the-code step, a 3,000-hit path and a class coverage block: `n-plus-one-scan` (§1–§7,
  moved here from the performance pack), `query-shape-scan` (§1–§8), `index-coverage-scan` (§1–§8;
  static lane always, read-only live lane), `schema-integrity-scan` (§1–§11), `migration-safety`
  (§1–§9, moved here from the backend pack and rewritten on this pack's operation-class model, with
  squawk, strong_migrations, django-migration-linter and Atlas lanes), `transaction-scan` (§1–§10)
  and `connection-config-scan` (§1–§9).
- **`/db-audit` rewritten.** The static lane always runs and dispatches every detector on a
  whole-repo run; the live lane runs only when a database is reachable, read-only, with
  `EXPLAIN ANALYZE` only on a target the user confirms is not production. Every candidate goes
  through a separate verifier (`templates/snippets/refute-before-report.md`), a fixed class ledger
  names an owner per row, and the verdict is `GO` / `GO-UNVERIFIED` / `NO-GO`.
- **`/db-fix`** closes an audit's findings one at a time: re-verify, a failing-first oracle test
  across the class (`templates/snippets/proof-oracles.md`), a root-cause fix in the project's own
  primitives, the owning detector re-run, a sibling sweep. It stops and asks before any migration on
  a populated table, destructive DDL, backfill or irreversible step.
- **One owner per class.** `@schema-reviewer` dropped its own SQL-injection, tenant and N+1 greps:
  it runs the detectors on the diff and grades their rows, routes SQL injection and tenant
  predicates to the security pack when installed (an inline, tagged fallback otherwise), and keeps
  the migration APPROVE gate. The Detectors sections of `transaction-isolation`,
  `connection-pooling`, `read-replicas`, `full-text-search` and `data-retention-pii` now point at the
  owning skill §, and name the classes no detector owns. `indexing-strategy`'s "Detect what is
  already wrong" points at `index-coverage-scan`'s live lane.
- **Wrong instructions corrected.** `@schema-reviewer` titled a missing FK index "BLOCKER" with no
  engine named, against its own hard rule; it is a REQUEST at most, never a BLOCKER on any engine,
  and a composite that does not lead with the FK column does not serve the check. Its N+1 example
  said "Measure: /profile-endpoint", a command that does not exist. The backend copy of
  `migration-safety` demanded `pt-osc` / `gh-ost` for MySQL index builds that InnoDB performs in
  place with DML permitted. `add-migration` and `ai-patterns/migrations.md` called `now()` volatile:
  it is STABLE, so `ADD COLUMN … DEFAULT now()` rewrites nothing (`clock_timestamp()`, `random()`,
  `gen_random_uuid()` are the volatile ones). `add-migration` never said that most runners wrap a
  migration in a transaction, which breaks `CREATE INDEX CONCURRENTLY` (MikroORM needs
  `isTransactional() { return false; }` plus `allOrNothing: false`); it now points at
  `migration-safety`'s runner table. `references/postgres.md` called 16 "the LTS-equivalent
  default": Postgres has no LTS line, and PG 18 adds native `uuidv7()` and B-tree skip scan.
- **`STACK.md`** names MikroORM, Sequelize, Drizzle, Knex, Mongoose, GORM, EF Core and Ecto, and
  points at the detectors' lane tables for every per-ORM fact that changes a verdict.
- **Minimal install** ships `migration-safety`, `n-plus-one-scan` and `query-shape-scan`.
  `schema-consistency-audit` moved to standard mode: it halts on a repo with no declared schema
  conventions, which a fresh project does not have.
- **`database-principles`: ~1,639 → ~1,634 always-loaded tokens.** Its enforcement line names the
  detectors, `/db-audit` and `/db-fix` instead of claiming `/db-audit` audits every MUST, and the
  leftmost-prefix bullet carries the PG 18 skip-scan exception.
- **Measured on a real defect.** `transaction-scan` found a write outside its transaction in
  `benchmarks/fixtures/node-api` (`src/services/order-service.js:36`) that the answer key had
  missed; it is recorded as NAPI-DATA-01.

**Known gap.** MongoDB's engine traps have no owning class yet: unbounded arrays (`$push` with no
`$slice`) against the 16 MiB document limit, collections with no `$jsonSchema` validator, a
primary-secondary-arbiter topology lowering the default write concern, and `$where` built from
strings. The Mongoose lanes cover only unbounded `find`, case-insensitive regex
(`query-shape-scan`) and the `TransientTransactionError` retry (`transaction-scan`).

**Upgrading.** `n-plus-one-scan` (from performance) and `migration-safety` (from backend) keep their
names, so every name-based reference still resolves. On `/setup-project --upgrade` or `--refresh`
with this pack selected, the installed copy is matched by name and replaced. On a project that has
the old owner pack but not this one, the study lists the installed copy as a target-only row
(`REVIEW: project-specific keeper OR deprecated upstream`); add this pack with
`/setup-project --include=database`, or record a keep with `apply-study-decisions.sh --keep=…`.

## 1.6.0 — 2026-08-22

- **Every pointer out of the rule resolves in the installed layout.** `database-principles.md`
  carried ten `ai-patterns/<x>.md` references and two `references/<engine>.md` ones, written
  pack-relative. The installer copies `ai-patterns/` into `ai/patterns/` and `references/` into
  `.claude/references/`, while rules land in `.claude/rules/` — so from the installed rule those
  paths resolved to `.claude/rules/ai-patterns/` and `.claude/rules/references/`, neither of which
  any install has. Both forms corrected. This is load-bearing rather than cosmetic: the pointer *is*
  the shrink strategy for this file, so a dangling one costs the whole lift.
- **The rule says which file carries the citation.** Its three MySQL source links were dropped as
  part of the shrink, leaving engine-specific claims — InnoDB auto-creating the FK index, the
  `LOCK=NONE` cascade restriction, INSTANT `ALTER` queueing behind an open transaction — sitting
  uncited in an always-loaded file. The links live in `ai/patterns/migrations.md` and
  `ai/patterns/indexing-strategy.md`, which the bullets already point at, so the fix is to say so:
  the header now states that the linked pattern carries the vendor citation for every engine claim
  below, and that none of them may be asserted without following the pointer to the doc that
  sources it.
- **`database-principles`: 8,000 → ~6,560 characters (~2,000 → ~1,639 always-loaded tokens)**,
  clearing the shrink debt carried over from the release that was asked for it and did not deliver.

## 1.5.0 — 2026-08-22

Pack-wide quality pass. The engine claims are engine-named and sourced throughout; the agents state
what is NOT their job; the commands, skills and patterns classify operations by what the engine
actually does rather than by row count, and decide whether an index is worth its write cost.

### Commands, skills and ai-patterns

- **`/add-migration` classifies by operation class, not row count.** Phase 2 replaces the
  size-tiered op table with three classes — metadata-only / in-place build-or-scan / rebuild-copy —
  read off each engine's own DDL support table and cited, plus a **MySQL fast-path probe**
  (`SHOW CREATE TABLE` for `ROW_FORMAT=COMPRESSED` and `FULLTEXT`,
  `INNODB_TABLES.TOTAL_ROW_VERSIONS` against the 64-version ceiling / `ERROR 4092`) that must run
  before any `ALGORITHM=INSTANT` claim. The closure-verb tiers key on the class; a class-1 op whose
  probe fails is a P0, not a P2.
- **The definition-lock queue is named as a first-class hazard** in `/add-migration`,
  `/migration-review`, `migrations.md` and `migration-rehearsal`. An online DDL "always requires
  [an exclusive metadata lock] in the final phase… when updating the table definition", and every
  statement arriving after the waiting DDL queues behind it — so the table is down for as long as
  the *oldest transaction* runs. Every DDL migration must now carry a blocker pre-flight
  (`performance_schema.metadata_locks` + `INNODB_TRX` / `pg_locks` + `pg_stat_activity`) and a
  bounded wait; MySQL's `lock_wait_timeout` default is one year, so unbounded is the shipped
  default. Absent lock timeout is a REQUEST-level finding whatever the op class.
- **The MySQL online-DDL falsehood is gone from every command, skill and pattern.** A secondary
  index build on InnoDB is In Place, does not rebuild the table, and permits concurrent DML.
  `pt-online-schema-change` / `gh-ost` are now justified by the three things native online DDL
  cannot do — no pause, no I/O throttle, replication lag — and any recommendation must name which
  applies. Added alongside: `LOCK=NONE` is refused on tables with `ON…CASCADE`/`ON…SET NULL`;
  `ADD FULLTEXT`/`ADD SPATIAL` do not permit concurrent DML; `ADD FOREIGN KEY` is `COPY` unless
  `foreign_key_checks` is disabled, and MySQL has no `NOT VALID`.
- **`indexing-strategy` can now decide whether an index is worth adding.** The 60-line index-type
  catalogue is deleted; in its place a three-input verdict — the query's measured share of total
  execution time (`pg_stat_statements` / `events_statements_summary_by_digest`), the recoverable
  fraction (rows read vs rows returned), and the write cost including the **Postgres HOT loss**
  (indexing a column the update path writes disqualifies heap-only tuples, so *every* index on the
  table pays per update). `WORTH IT` / `NOT WORTH IT` / `UNJUSTIFIED` are the three outcomes; a
  proposal with a blank in the block is invalid. The invented "indexes > 3× table size" budget and
  the "< 1000 rows" folklore are replaced by their determinants. Net 188 → 161 lines.
  `/optimize-query` gates every index proposal on that verdict.
- **The FK-index advice inverts per engine.** InnoDB creates the referencing-table index
  automatically, so the MySQL finding is the *redundant* leftover (`sys.schema_redundant_indexes`),
  not a missing index; Postgres still needs it added explicitly.
- **`sharding-partitioning` is a decision artifact.** Deleted: the shard-routing/rebalancing
  encyclopedia, the managed-service catalogue, and the "Read replicas (before sharding)" stub that
  `read-replicas.md` superseded in 1.3.0. Added the check that actually ends most partitioning
  proposals — **every unique key, primary key included, must contain all the partition-key
  columns** — plus the two benefits partitioning buys and the fact that hash partitioning buys
  neither. The scale-signal table now keys on write IOPS rather than storage size. 164 → 90 lines.
- **`migration-rehearsal` gained a MySQL lane**, so the gate it feeds is reachable on both engines.
  Restore, baseline, an MDL-aware lock observer, an algorithm probe that states `ALGORITHM=` so the
  engine errors instead of silently downgrading, and the `pt-osc --dry-run` fallback reported as
  `PARTIAL`. Documented gotchas: a logical restore resets `TOTAL_ROW_VERSIONS` and so hides the
  ceiling; a rehearsal on an idle copy cannot reproduce the definition-lock queue at all.
- **`/db-audit` has a real MySQL path for every check** (`sys.schema_unused_indexes`,
  `sys.schema_redundant_indexes`, `sys.schema_tables_with_full_table_scans`,
  `events_statements_summary_by_digest`, `information_schema.TABLES.DATA_FREE`), and dispatches
  `database-optimizer` scoped to surfaces the engine has — **InnoDB has no vacuum and no dead-tuple
  bloat**, so a bloat finding there is a fabrication, not a false positive. Slow-query findings now
  report share of total execution time, the input the index decision needs.
- **`schema-consistency-audit`: 12 detectors → 11**, and findings rank by data-integrity risk
  instead of detector index. Index-naming and fk-naming merged into one low-risk `object-naming`
  detector whose strategy is the engine's in-place rename — the old `simple` strategy ordered a
  drop-and-recreate index build for a cosmetic gain. New `integrity_class` field
  (corrupts-data / loses-precision / breaks-queries / cosmetic) does the ranking.
- **`schema-diff`** emits the fix command in the project's detected migration tool instead of
  hard-coding Prisma, and states plainly that autogenerate cannot tell a rename from a drop+add.
- Fixed: the MySQL FULLTEXT "ignores words in > 50% of rows" claim is **MyISAM-only** and was
  asserted under an InnoDB heading (the neighbouring `innodb_ft_min_token_size` default of 3 was
  and is correct); `data-retention-pii`'s boundary line no longer says the security-pack reviewer
  "is being authored" — it shipped; `connection-pooling`'s fleet-ceiling halt now names where each
  reserve term is read from, so the arithmetic it demands can actually be closed;
  `transaction-isolation`'s Adapt table labels its isolation levels as syntax examples rather than
  implied recommendations, and gives the one reason (InnoDB gap-lock contention) that does justify
  a default change.
- **Fabricated measurements removed from every template** that taught them: `/add-migration`'s
  "measured ~2-5m" inside the gate that exists to stop exactly that, its "rehearsal passed
  (forward 4.2min…)" output line, and `/optimize-query`'s "820ms → 8ms". All are now
  `<measured-forward>` / `<p95-before> → <p95-after>` slots.
- **Command fallbacks are declared literal copies.** `_examples/{add-migration, migration-review,
  db-audit, optimize-query}.md` carry `generated-from:`, so check 8b holds them line-for-line
  against their sources (COPY-DRIFT). The abridged forms had been dropping the Migration-Safety
  Gate, the honesty clause, `--plan`, the per-engine check paths and the `## Related`
  sibling-boundary section — on a greenfield project the fallback *is* the artifact, so those were
  the sections most needed and least present. `_examples/{transaction-isolation,
  data-retention-pii}.md` regained their `## Related` boundary sections.

### Agents and rule

- **Online-DDL truth, agents + rule.** `CREATE INDEX` on InnoDB is in-place with concurrent DML
  permitted; `pt-online-schema-change` / `gh-ost` are for `COPY`-class operations
  (column type change, FK add with `foreign_key_checks` on), replication-lag throttling, or a
  pausable build — not a blanket substitute for native `ALTER`. Corrected in
  `agents/{schema-reviewer,schema-architect,query-optimizer}.md` and
  `rules/database-principles.md`. Sources cited inline.
- **Operation class replaces row count.** `schema-reviewer`'s concurrent-write-safety table is now
  per-engine and keyed on the algorithm the engine picks (metadata-only / INSTANT / in-place
  rebuild / COPY), with the InnoDB INSTANT exclusions (`ROW_FORMAT=COMPRESSED`, `FULLTEXT`, the
  row-version ceiling) as a check the reviewer must run. Its halt and D2 changed with it.
- **Metadata locks** are named as a first-class hazard for the first time: an INSTANT `ALTER`
  still queues behind a long transaction, and every later query queues behind the `ALTER`. D2 now
  requires a pre-flight blocker check plus a bounded wait. `LOCK=NONE` is also documented as
  unavailable on tables carrying `ON…CASCADE` / `ON…SET NULL` — which collides with the rule's own
  explicit-`ON DELETE` MUST.
- **FK indexing is engine-split.** InnoDB auto-creates the referencing-table index; Postgres does
  not. The MySQL finding is the redundant leftover, not the missing index.
- **`database-optimizer` rewritten.** Deleted the three sections duplicating `connection-pooling`,
  `read-replicas` and `sharding-partitioning`, and the cloud-DB catalogue. It now owns memory/cache
  sizing (vendor rules cited, not invented percentages), the reclaim path as an explicit
  Postgres-VACUUM-vs-InnoDB-purge split, and storage tier — with a Boundary table naming every
  surface it delegates.
- **`query-optimizer`** gained the MySQL EXPLAIN lane and the write-cost half of the index verdict
  (share of total execution time vs write amplification, with the counters to read for each);
  invented latencies in its output template replaced with measured-value slots.
- **`schema-architect`** no longer invents retention periods or the compliance regimes behind them
  (halt + `<TBD>`), points at `data-retention-pii.md` (the old link was to a file that never
  existed), and carries MySQL rows in its column-type table.
- **Rule shrunk and re-aimed.** `rules/database-principles.md`: the duplicated Review checklist and
  the five paragraph-length pattern summaries are gone (~2.2k chars of always-loaded duplication);
  the bare `(cores*2 + spindles)` pool bullet is deleted in favour of the fleet-ceiling invariant
  the same file already stated correctly; thresholds with no determinant replaced by the
  determinant. Net 8045 → 7754 bytes while adding four sourced engine mechanisms.
- **Fallbacks repaired.** All four agent `_examples/` gained the `## Related` sibling-boundary
  section they had been dropping, so a greenfield project no longer receives agents with no idea
  what is not their job. `_examples/schema-reviewer.md` regained the entire APPROVE gate (D1–D5,
  the unmeasured-lock halt, the D-line output block) that shipped in 1.4.0 and never reached the
  fallback.
- `_topics.md`: the rule topic is named `database-principles` (it was `- name: database`, copied
  from the backend pack's unrelated data-access rule, and its `sections:` list described that file
  rather than this one).


CORRECTED IN AUDIT (defects found in this release before it shipped — each re-fetched)
- **`EXPLAIN ANALYZE FORMAT=JSON` errors on every MySQL version.** It was input 2 of the indexing
  worth-it verdict, so that input was unobtainable on MySQL. `EXPLAIN ANALYZE` "always uses the
  `TREE` output format" and `FORMAT=JSON`/`TRADITIONAL` with it "always raises an error"
  (`ERROR 1235`) — dev.mysql.com/doc/refman/8.4/en/explain.html. `rows_examined_per_scan` /
  `rows_produced_per_join` belong to plain `EXPLAIN FORMAT=JSON`, which is an estimate with no
  execution. The pattern now reads rows off the TREE iterators and says the counter totals all
  `loops`. `query-optimizer:32` and `database-principles:49` had it right all along.
- **The FK-redundancy rule was inverted**, in the always-loaded rule and in the APPROVE-gate
  reviewer. MySQL: the auto-created FK index "might be silently dropped later if you create another
  index that can be used to enforce the foreign key constraint" — so the leading-column case is the
  one that self-resolves, and when the composite does *not* lead with the FK column the
  single-column index is **required**, not redundant. "Redundant" was the wrong label on both sides
  of the split. All nine sites now state both branches and say a drop is safe only in the first.
  `schema-architect`'s example was self-refuting (`(tenant_id, customer_id)` does not lead with the
  FK column, so the auto index survives and is required).
- **`SET NOT NULL` was classed 3 against the row it quotes.** MySQL 8.4 Online DDL Operations gives
  "Making a column NOT NULL": In Place Yes, Rebuilds Table Yes, **Permits Concurrent DML Yes** — an
  in-place rebuild that stays online. The three-class taxonomy had no slot for it because it
  conflated "rebuild" with "blocks writes", so the op drew a P0 and a maintenance window. Class 3 is
  now explicitly a statement about cost, not blocking; the tier table keys P0 off the engine's
  `Permits Concurrent DML` column instead.
- **`information_schema.STATISTICS.CARDINALITY` cannot answer the selectivity question.** STATISTICS
  covers *indexed* columns only and CARDINALITY estimates unique values "in the index" — but the
  input is offered to decide whether to index a column that has no index, so on MySQL it returns
  nothing. Postgres `pg_stats.n_distinct` genuinely works there; the MySQL twin was not equivalent.
  The executable answer (`SELECT COUNT(DISTINCT col)/COUNT(*)`) is now given.
- **The online-FK recipe's safety step was not a barrier.** With `LOCK=NONE` + `foreign_key_checks=0`
  writes proceed unchecked, so any row arriving between the step-1 anti-join and the ALTER's
  completion is never verified — and MySQL has no `VALIDATE CONSTRAINT` to close the window. Both
  honest resolutions are now offered and one must be chosen: `LOCK=SHARED` (no row can arrive, so
  the proof holds) or `LOCK=NONE` plus a re-run of the anti-join after commit, which covers exactly
  the window because post-commit writes are constraint-checked.
- **Fallbacks kept vendor quotes and dropped their URLs.** `_examples/database-optimizer.md` carried
  the `shared_buffers` 25%/40% and `innodb_dedicated_server` 128MB/×0.5/×0.75 numbers with zero
  sources, inside a file that says "cite the rule, never invent a percentage" — and on greenfield the
  fallback is the only artifact delivered. Sources restored across the database fallbacks
  (optimizer, query-optimizer, indexing-strategy, sharding-partitioning, schema-architect).

## 1.4.0 — 2026-07-10

- add-migration Migration-Safety Gate (D1 reversible · D2 online-safe with a MEASURED lock/backfill
  profile ≤ SLO · D3 index coverage by EXPLAIN · D4 rename/type-change backfill+dual-write plan · D5
  no data loss); any unmet/unverified dim → INCOMPLETE, grounded in the migration-rehearsal report.
- schema-reviewer: APPROVE is now a positive evidenced claim; halt forbids APPROVE on an
  unmeasured-lock populated-table migration (downgrade to BLOCK).

## 1.3.0 — 2026-07-10

- ai-patterns +3: full-text-search (engine text primitive + ranking vs LIKE-scan),
  connection-pooling (bounded pool sizing/mode, pgbouncer txn-mode, serverless proxy), read-replicas
  (lag-tolerant read routing / read-your-writes).

## 1.2.0 — 2026-07-09

- ai-patterns +2: transaction-isolation (DB-engine locking/isolation/deadlock-avoidance/MVCC — the
  engine-semantics counterpart to backend's service-scope transaction-boundary) and
  data-retention-pii (PII classification, retention/purge mechanism, erasure-vs-FK, at-rest
  encryption — the storage-mechanics counterpart to security's data-privacy-reviewer). Backing
  MUST/SHOULDs + checklist in database-principles.

## 1.1.1 — 2026-06-14

- schema-consistency-audit skill: added `name:` frontmatter field (was missing).
