# Precedents: Data (transactions, migrations, types, tenancy, connections, retention)

The verifier opens this for a correctness candidate in the data domain ([`refute-before-report.md`](../refute-before-report.md) § 4).
Cost classes (plans, indexes, N+1, pool size) are in [`performance.md`](performance.md). A match makes the candidate **Hardening**;
the **Flips** evidence makes it a candidate again. Numbers are stable.

## Transactions and concurrency

1. **One SQL statement is atomic.** `UPDATE … SET n = n - 1 WHERE id = $1 AND n >= 1` is the fix for a lost update. Flips: the value is computed in the app and written back.
2. **A race needs a named interleaving and a named loss.** "Not in a transaction" with no rule at risk is Hardening.
3. **`get_or_create`, `firstOrCreate` and `upsert` are safe with a unique constraint** and the loser's error handled. Flips: no index, or one that differs in case, tenant or NULLs.
4. **Optimistic locking or SERIALIZABLE is right with a bounded retry** of the whole transaction, side effects outside. The fault is no retry.
5. **Savepoints in moderation are fine.** Flips: in hot loops, past 64 per backend, or with replica reads beside long transactions.
6. **An outbox insert inside the transaction is the right pattern.** The fault is HTTP, a queue publish, mail or a payment call between open and commit.
7. **Last writer wins is right** where overwriting is the meaning (a display name), or one writer owns each key.
8. **One statement reads one snapshot.** A report that sums across two statements can skew.
9. **`SKIP LOCKED` belongs on queue-like tables.** One consumer needs none. The fault is two workers claiming with `SELECT` then `UPDATE`.
10. **Advisory locks are fine.** The fault is a session-level one behind a transaction pooler, or one not released on error.
11. **Money, stock, quota and single-use races are security's** (`logic-race-scan`) when that pack is installed.

## Migrations

12. **A blocking statement on a table created in the same migration, or empty, is not a finding.**
13. **Metadata-only in Postgres:** `ADD COLUMN … DEFAULT <constant>` (11 or later), widening `varchar`, `varchar` to `text`, `DROP COLUMN`. The finding, if any, is a missing `lock_timeout`.
14. **InnoDB secondary indexes build in place with writes allowed.** Flips: FULLTEXT or SPATIAL.
15. **A lock timeout set by the runner or a wrapper is the control.** Read the runner first, then § 42.
16. **No down migration is fine where the policy is forward-only.** Flips: the convention is reversible and the step destroys data.
17. **Drop and rename break the running version, not the lock.** Clear once no code names the column and the ignore step has shipped.

## Types, constraints and the model

18. **`float` is a finding for money only.** Minor units in `bigint` with a currency column are right.
19. **`timestamp without time zone` is right for wall-clock values** (opening hours, a local appointment with its zone). It is a finding for instants.
20. **`varchar(n)` or `text` is style** unless `n` truncates or refuses valid input.
21. **Log, event, audit and line-item tables have no natural key.**
22. **NULLs are distinct in a unique constraint.** Flips: the rule is one per tenant including NULL.
23. **Sequence gaps are normal.** Flips: the law wants consecutive invoice or receipt numbers.
24. **`int4` keys are fine on bounded tables.** Flips: an append-heavy table, with its growth rate.
25. **No FK is a known trade-off** across databases, or where rows outlive the parent, with a scheduled orphan check.
26. **`ON DELETE CASCADE` on owned children is intended.** Flips: a shared table, or from a user or tenant into invoices, ledger, audit.
27. **A constraint that is not enforced is no control:** Postgres 18 `NOT ENFORCED`; SQLite FKs without `PRAGMA foreign_keys = ON` per connection.
28. **A nullable column with a reason is fine.** The fault is code that dereferences it unchecked.

## Tenancy, soft delete and access

29. **RLS is a second layer when the database is private;** the fault is the missing tenant predicate. Flips: clients reach the database directly (Supabase, Hasura): critical, to security.
30. **Unfiltered soft-deleted rows are right in audit, admin, restore and erasure** through the ORM's named escape. The fault is a raw query, join or aggregate on a user's page.
31. **A view or policy that applies the filter is the control.** Over RLS tables the view must be `security_invoker`.
32. **A global unique key is right on a global identity table.** On a tenant's table it blocks the same email twice and leaks that it exists.

## Connections, poolers, replicas, timeouts

33. **Protocol-level prepared statements work behind PgBouncer transaction mode** from 1.21 with `max_prepared_statements` above 0. SQL `PREPARE`, session `SET`, `LISTEN` and session locks do not.
34. **`SET LOCAL` in a transaction is safe behind a pooler.** A session `SET` of the tenant is the fault: the next client inherits it.
35. **Analytics on a replica is fine.** Read-after-write on a replica is the fault; a sticky primary or an LSN wait is the control.
36. **A global `statement_timeout` is not expected.** Look for a per-role or per-connection one; migration and report roles may be longer.
37. **A pool that checks on borrow, or expires below the server's and load balancer's idle limit, is safe** from "server has gone away".

## Backups and retention

38. **Derivable data needs no restore drill;** records of fact do.
39. **Test stacks may skip the final snapshot and deletion protection.**
40. **A legal hold or an undo window with a purge is not an erasure fault.** Setting only `deleted_at` is.

## From real audits

41. **Under RLS an `ILIKE` predicate never uses its index:** `~~*` is not leakproof, so the policy runs first. A trigram index helps a superuser's `EXPLAIN`, not the app's. Prove with `EXPLAIN` as the app role. Flips: the search role bypasses RLS.
42. **`SET LOCAL lock_timeout` outside a transaction does nothing.** A file that opts out of the runner's transaction (`CREATE INDEX CONCURRENTLY`) needs a session `SET`, or `set_config` inside each `DO` block.
43. **`NOT VALID` then `VALIDATE` in one transaction gains nothing:** the first lock is held through the check. Use two migrations. An empty table is § 12.
