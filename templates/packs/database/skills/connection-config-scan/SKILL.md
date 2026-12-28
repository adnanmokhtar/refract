---
name: connection-config-scan
description: "Checks every database client for missing limits: statement, lock and idle-in-transaction timeouts, pool size against the server, pooler and serverless traps, stale replicas, leaks. For an app that hangs, runs out of connections or reads old data."
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# connection-config-scan

The fault here is often a line that is **not** there. So start from the clients, not from a search: list every place that builds a client, pool or datasource (the app, each worker, a second service, a script production runs), and fill one row for each.

| Client (`path:line`) | pool max | wait for a connection | statement | lock | idle in transaction | lifetime |
|---|---|---|---|---|---|---|

An empty cell with nothing behind it (role, server, pooler) is a finding on that client's line. **One limit never stands for another**, and one client's settings never cover the next. A setting that is read and never handed to the driver does nothing.

## Run it

```bash
bash <this skill's folder>/scripts/connection-config-scan.sh <root>
```

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

A 0 in 5a, 5b or 6 means not set in this repository; it may be set on the server, so name the check, `SHOW …` as the application's role (`references/live-lane.md`). ORM, driver and engine facts: the one sheet for the stack found (`mikro-orm.md`, `django.md`, `engines.md` and so on) in the `n-plus-one-scan` skill's references folder.

## Classes

- **§1 A client per request**, call or tenant (high in serverless or under load, else medium). Safe: .NET's `NpgsqlConnection` per call.
- **§2 The budget** (high over the limit, medium within 10%). Pool max × processes per pod × **maximum** replicas, plus a rolling deploy's extra pods, jobs, exporters, consoles; against `max_connections` less the reserved ones, or the pooler's two limits. Cite every term. One you cannot read is `UNKNOWN`, never a guess, and the row is `[report-flagged]`.
- **§3 Pooler in transaction mode** (high when a lock or tenant context breaks, else medium): session `SET`, session advisory locks, `LISTEN`, temp tables, migrations, named prepared statements on PgBouncer before 1.21. Tenant context lost here is also a security row.
- **§4 Serverless with raw connections** (high).
- **§5 No statement timeout** (medium, high on a small request pool). Reports and migrations get their own role, not one global value.
- **§6 No idle-in-transaction limit, no lock limit** (medium); ask for each alone. Without the first, one stuck request keeps its locks and stops vacuum. Postgres also has `transaction_timeout` from 17; `idle_session_timeout` is another thing. MySQL: `innodb_lock_wait_timeout`, `wait_timeout`.
- **§7 No wait limit, lifetime or check** (high when requests are unbounded, else medium). node-postgres waits for ever by default. The lifetime must be below the load balancer's or server's idle cut.
- **§8 A read that must be fresh, sent to a replica** (medium, high for permission, balance and uniqueness checks); also a job that runs right after the write that queued it. Safe: a read sent to the primary on purpose after a write, a read inside the write's transaction, lists that may lag.
- **§9 Not released on every path** (high). Safe: `pool.query`, framework-managed sessions.

## Proof

§2 is arithmetic. The rest: make it happen (a sleep past the limit, every connection held, a paused replica) and see it end in time. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) (V22). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md).

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who meets it, the fix in this project's own primitive, and the proof, `[report-with-fix]` when it ran, else `[report-flagged]` with the check that settles it. Then the `Verification:` line and buckets of [`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 5, and for **every** class one of `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)`, `Live, unreviewed (k groups / n hits)`. Over about 100 hits: rank by who reaches them, read the top 30 groups, list the rest as unreviewed.
