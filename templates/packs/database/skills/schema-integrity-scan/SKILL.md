---
name: schema-integrity-scan
description: "Walks every table for rules only the code keeps: references with no foreign key, values not unique, times with no zone, float money, missing NOT NULL or CHECK, risky cascades, shown deleted rows. For schema audits and duplicate, orphaned or bad data."
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# schema-integrity-scan

The database is the last guard on the data. So two rules differ from other detectors. **A check in code is not a constraint:** two requests pass it together. And **no reader in this tree is not a refutation:** other writers exist.

**Walk the schema's final shape table by table, column by column**, not from a search result: a missing constraint has no text to find. For uniqueness go from the code to the schema: list every one-row lookup, find-or-create and upsert, every outside id, code, slug, email and idempotency key, then find its unique key.

## Run it

```bash
bash <this skill's folder>/scripts/schema-integrity-scan.sh <root>
```

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

Group H (`scripts/schema-facts.py`) is that walk done by a parser for SQL, Prisma, Django and Rails schemas; read decorator, JPA, Go and Laravel models by hand. 3b lists the one-row lookups to match against it.

ORM, driver and engine facts: the one sheet for the stack found (`mikro-orm.md`, `django.md`, `engines.md` and so on) in the `n-plus-one-scan` skill's references folder.

## Classes

- **§1 Reference with no foreign key** (high on ownership or money, else medium). An ORM relation, an index or a name is not one; look for the switch that turns them off. Safe: an outside system's id, another database, log rows meant to outlive the parent. `tenant_id` everywhere is one decision, so one row.
- **§2 Delete rule** (critical when a cascade reaches records of fact: orders, invoices, payments, ledger, audit; low when unstated). A soft-deleted parent fires no cascade.
- **§3 Unique in code only** (high for identity, money, outside and idempotency keys, else medium), or in the wrong scope: global on a tenant table, blind to letter case, blind to soft delete. A unique key on a normalised copy counts.
- **§4 Money as float** (critical in a ledger or payment, else high); also Postgres `money` and a number type that loses digits. Safe: ratings, measures, coordinates.
- **§5 Moment with no zone** (high when it drives billing or expiry, else medium): `timestamp` on Postgres, Prisma `DateTime`, Rails `datetime`, MySQL `DATETIME`; MySQL `TIMESTAMP` ends in 2038. The only writer is an ORM that always writes UTC: `[report-flagged]`. Safe: a date, opening hours meant as local time.
- **§6 Rule the database does not hold** (high for balance, quantity, state, else medium): free-text status, a nullable value the code assumes, an enum stored by position, MySQL non-strict mode, `INSERT IGNORE`.
- **§7 32-bit key on a growing table** (high on events and orders, else low), or a reference narrower than its key. SQLite's integer key is 64-bit.
- **§8 Schema sync or destroy in production** (critical): `synchronize`, `db push`, `ddl-auto: update`, `schema:update` in the config, image, start script or pipeline production uses.
- **§9 Deleted rows shown** (high on a user path): raw SQL, joins, counts, exports or `unscoped` reads that skip the filter. Safe: admin, restore and erase paths. A hand-made soft delete has no filter at all: check each read.
- **§10 Personal data with no end** (medium, high under regulation): no retention job, or an erasure blocked by a foreign key or by copies in JSON. Never invent a period: `<TBD: no declared policy>`.
- **§11 Gapless number from a sequence** (high where law requires no gaps): name the rule, or flag it.

## Proof

A static fact with its full trace may be reported without a run. Otherwise do the bad write in a transaction rolled back on a non-production copy and see it refused; for §3, parallel creates with one key leave one row. Orphans and duplicates in live data: `references/live-lane.md`. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) (V6, V15, V17 to V21, V23). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md).

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who meets it, the fix in this project's own primitive, and the proof, `[report-with-fix]` when it ran, else `[report-flagged]` with the check that settles it. Then the `Verification:` line and buckets of [`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 5, and for **every** class one of `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)`, `Live, unreviewed (k groups / n hits)`. Over about 100 hits: rank by who reaches them, read the top 30 groups, list the rest as unreviewed.
