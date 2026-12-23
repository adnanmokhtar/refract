---
name: schema-integrity-scan
description: Use when asked to audit, review or check a database schema, entities or models before release or handover, or why duplicate, orphaned or wrong data appears. Walks every table for references with no foreign key, unique values with no unique constraint, times with no zone, money as float, missing NOT NULL or CHECK, risky cascades, schema sync in production and soft-delete leaks.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# schema-integrity-scan

The database is the last guard on the data. What only the code promises breaks with two requests at once, a script, another service, or the next version.

So two rules differ from other detectors. **A check in code is not a constraint.** And **no reader in this tree is not a refutation**: other writers exist.

## Walk each table

Take the schema's final shape, table by table, and answer for every column. Do not start from a search result: a missing constraint has no text to find.

| Column | Question |
|---|---|
| points at another row (`*_id`, `*_by`, camelCase too, any relation property) | is there a foreign key **in the database**? (§1) what happens on delete? (§2) |
| looked up expecting one row, upserted by, found-or-created by, an outside id, code, slug, email, idempotency key | UNIQUE, in the right scope? (§3) |
| money | exact decimal or integer minor units? (§4) |
| a moment in time | does the type hold a zone? (§5) |
| status, quantity, balance, a value the code cannot do without | NOT NULL, CHECK? (§6) |
| key | 64-bit, and the reference as wide? (§7) |

For the unique row, go from the code to the schema: list every one-row lookup and upsert, then find its unique key.

## Run it

```bash
bash <this skill's folder>/scripts/schema-integrity-scan.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

Group H (`scripts/schema-facts.py`) is that walk done by a parser; 3b is the list of one-row lookups to match against it. H reads SQL, Prisma, Django and Rails schemas; read decorator, JPA, Go and Laravel models by hand.
Facts for one ORM, driver or engine: open the one sheet for the stack found (`mikro-orm.md`, `prisma.md`, `django.md`, `rails.md`, `engines.md` and so on) in the references folder of the `n-plus-one-scan` skill.

## Classes

**§1 Reference with no foreign key** (high on ownership or money, else medium). An ORM relation, an index or a name is not one. Look also for the switch that turns them off. Safe: an outside system's id, another database, log and event rows meant to outlive the parent. `tenant_id` everywhere is one decision, so one row. Fix: clean orphans, add `NOT VALID`, then `VALIDATE`.

**§2 Delete rule** (critical when a cascade reaches records of fact: orders, invoices, payments, ledger, audit; low when unstated). A soft-deleted parent fires no cascade.

**§3 Unique in code only** (high for identity, money, outside and idempotency keys, else medium). Also wrong when the scope is wrong: global on a tenant table, blind to letter case, blind to soft delete. A unique key on a normalised copy counts. Safe: log and line tables. Fix: remove duplicates, then a unique index, and handle its error as "already exists".

**§4 Money as float** (critical in a ledger or payment, else high). Also Postgres `money`, and a number type that loses digits. Safe: ratings, measures, coordinates.

**§5 Moment with no zone** (high when it drives billing or expiry, else medium). `timestamp` on Postgres, Prisma `DateTime`, Rails `datetime`, MySQL `DATETIME`; MySQL `TIMESTAMP` ends in 2038. If the only writer is an ORM that always writes UTC: `[report-flagged]`. Safe: a date, opening hours meant as local time.

**§6 Rule the database does not hold** (high for balance, quantity, state, else medium). A free-text status, a nullable value the code assumes, an enum stored by position, MySQL non-strict mode, `INSERT IGNORE`.

**§7 32-bit key on a growing table** (high on events and orders, else low), or a reference narrower than its key. SQLite's integer key is 64-bit.

**§8 Schema sync or destroy in production** (critical). `synchronize`, `db push`, `ddl-auto: update`, `schema:update`, in the config, image, start script or pipeline production uses. A dev-only script behind a guard is hardening.

**§9 Deleted rows shown** (high on a user path). Raw SQL, joins, counts, exports or `unscoped` reads that skip the soft-delete filter. Safe: admin, restore and erase paths. A hand-made soft delete has no filter at all: check each read.

**§10 Personal data with no end** (medium, high under regulation). No retention job, or an erasure blocked by a foreign key or by copies in JSON. Never invent a period: `<TBD: no declared policy>`.

**§11 Gapless number from a sequence** (high where law requires no gaps). A rolled-back issue leaves a gap. Name the rule, or flag it.

## Proof

- §1, §2: insert an orphan, delete a parent, in a transaction rolled back on a non-production copy. §3: parallel creates with one key leave one row. §4, §5: value tests (0.1 + 0.2, a second time zone). §6: a raw bad insert is refused. §7: the sequence near its end. §8: load the production profile and assert sync is off. §9: delete a row, then every read, count and export.
- A static fact with its full trace may be reported without running these. Counting orphans and duplicates in live data: `references/live-lane.md`.

Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) (V6, V15, V17 to V21, V23). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md). Standard: DATA-1, 3, 4, 8, 9, 11, 13; money shape `THR-MONEY`.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who reaches it, the fix in this project's own primitive, the proof. Tag it `[report-with-fix]` (the proof ran) or `[report-flagged]` (one link is unproven: name it and the check that settles it).

Then `Verification: n candidates → f findings · u unconfirmed · h hardening · r refuted`, and one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (k groups / n hits)`. "No findings" without those lines is not a result.

- A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it as a second pass and tag it `self-verified`.
- Label every number measured or estimated. Name no table, column or index that no schema file holds.
- Over about 100 hits: dismiss a folder with one read, group by helper and table, rank by who reaches it, read the top 30 groups, list the rest as unreviewed.
