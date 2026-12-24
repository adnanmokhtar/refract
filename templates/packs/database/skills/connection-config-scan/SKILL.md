---
name: connection-config-scan
description: Use when asked to audit, review or check how an app connects to its database before release or scaling, or why it hangs, runs out of connections or reads old data. Checks every client for statement, lock and idle-in-transaction limits, pool size against the server's maximum, a client per request, pooler and serverless traps, replica reads and connections never released.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# connection-config-scan

The fault here is often a line that is **not** there. So start from the clients, not from a search: list every place that builds a client, pool or datasource (the app, each worker, a second service, a script production runs), and fill one row for each.

| Client (`path:line`) | pool max | wait for a connection | statement | lock | idle in transaction | lifetime |
|---|---|---|---|---|---|---|

An empty cell with nothing behind it (role, server, pooler) is a finding on that client's line. **One limit never stands for another**, and one client's settings never cover the next. Read a value through its real path, env to config to driver option: a setting that is read and never handed to the driver does nothing.

## Run it

```bash
bash <this skill's folder>/scripts/connection-config-scan.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

Group 6b prints that table's timeouts per file; group 2 holds the terms of the budget; a 0 in 5a, 5b or 6 means "not set in this repository".
Facts for one ORM, driver or engine: open the one sheet for the stack found (`mikro-orm.md`, `prisma.md`, `django.md`, `rails.md`, `engines.md` and so on) in the references folder of the `n-plus-one-scan` skill.

## Classes

**§1 A client per request** (high in serverless or under load, else medium). Built inside a handler, a call or per tenant with no cap; a connection held for the whole request. Safe: once per process; .NET's `NpgsqlConnection` per call.

**§2 The budget** (high when over the limit, medium within 10%). For each kind of process: pool max × processes per pod × **maximum** replicas, plus a rolling deploy's extra and ending pods, jobs, exporters, consoles. Compare with `max_connections` less the reserved ones, or with the pooler's two limits. Cite every term; a term you cannot read is `UNKNOWN`, never a guess, and the row is `[report-flagged]`. Go's default has no maximum.

**§3 Pooler in transaction mode** (high when a lock or tenant context breaks, else medium). Session `SET`, session advisory locks, `LISTEN`, temp tables, named prepared statements on PgBouncer before 1.21, migrations through it. Fix: `SET LOCAL`, transaction locks, a direct URL. Tenant context lost here is also a security row.

**§4 Serverless with raw connections** (high). Fix: a proxy or pooler, one connection per instance.

**§5 No statement timeout** (medium, high on a small request pool). Safe: set on the role. Give reports and migrations their own role rather than one global value.

**§6 No idle-in-transaction limit, no lock limit** (medium). Ask for each alone. Without the first, one stuck request keeps its locks and stops vacuum for as long as the process lives. Postgres: `idle_in_transaction_session_timeout`, `lock_timeout`, and `transaction_timeout` from 17; on MySQL `innodb_lock_wait_timeout` and `wait_timeout`. `idle_session_timeout` is another thing.

**§7 No wait limit, lifetime or check** (high when requests are unbounded, else medium). node-postgres waits for ever by default. The lifetime must be below the load balancer's or server's idle cut.

**§8 A read that must be fresh, sent to a replica** (medium, high for permission, balance and uniqueness checks). Also a job that runs right after the write that queued it. Safe, and not to be reported: a read sent to the primary on purpose after a write, a read inside the write's transaction, lists and reports that may lag. MikroORM sends plain reads to a replica by default once replicas are set.

**§9 Not released on every path** (high). A checkout, cursor or query runner with no `finally`, `defer` or `with`. Safe: `pool.query`, framework-managed sessions.

A setting may live outside the repository: say "not set here" and name the check, `SHOW …` as the application's role (`references/live-lane.md`).

## Proof

§2 is arithmetic with every term cited. §5: through the app's own pool, a sleep longer than the limit is cancelled. §6: open a transaction, wait, and the server ends it; hold a row lock, and the other update fails in time. §7: hold every connection, and the next request fails instead of hanging. §8: pause the replica, write, read. §9: force the error path twice as many times as the pool is large; a normal request still works. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) (V22). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md). Standard: CWE-400, CWE-770, CWE-772.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who reaches it, the fix in this project's own primitive, the proof. Tag it `[report-with-fix]` (the proof ran) or `[report-flagged]` (one link is unproven: name it and the check that settles it).

Then `Verification: n candidates → f findings · u unconfirmed · h hardening · r refuted`, and one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (k groups / n hits)`. "No findings" without those lines is not a result.

- A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it as a second pass and tag it `self-verified`.
- Label every number measured or estimated. Name no table, column or index that no schema file holds.
- Over about 100 hits: dismiss a folder with one read, group by helper and table, rank by who reaches it, read the top 30 groups, list the rest as unreviewed.
