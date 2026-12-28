# Proof oracles: data, writes (lost update, uniqueness, transactions, deadlock)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Real ORM, real engine in a container: SQLite or a fake hides the race, the lock and the plan. Seed at the production growth class. Settled questions: [`../precedents/data.md`](../precedents/data.md).

## Oracles

- **Invariant under concurrency** (V5, V6, V9, V10): after N barrier-synchronised operations a stated invariant holds
- **Constraint rejection** (V6, V20, V21): a raw write as the app role is rejected with the constraint's SQLSTATE
- **Fault injection** (V7, V8): failing step k of a multi-step write leaves no partial state and no side effect

## Invariant under concurrency

**Fails first when** N concurrent operations break it: seed stock 10, fire 20 reservations at the real endpoint, and there are more
than 10 successes or the stock is not 0 (above 0 is lost decrements).

A pass by luck proves nothing, so fix the interleaving: a two-party latch between the read and the write (a spy on the read that
awaits the barrier), or two raw connections stepped by hand (both read, then each writes and commits), or a Postgres
`isolationtester` `.spec`.

What hides the race: a test that wraps itself in one transaction shares one connection. Turn it off: pytest
`django_db(transaction=True)` with `connection.close()` at the end of each thread; no `@Transactional` on the JUnit test; RSpec
`use_transactional_tests = false`. PHPUnit has no in-process threads: step two PDO connections, or fire at a served instance.

## Fault injection

**Fails first when** making step k fail leaves a partial row, or a side effect (email, webhook, queue message) fires for a
transaction that rolled back. Mock the gateway to throw once, call the use case, assert no row, stock unchanged and an empty
outbox. Stronger: pre-insert a row that makes step k violate a constraint, so the failure is inside the transaction and not in a mock.

## Class variants

### V5. Lost update (read-modify-write): invariant under concurrency

- the same endpoint × N; two endpoints on one counter (debit and refund, redeem and cancel); bulk against single
- the same idempotency key replayed at once; two app processes (an in-process mutex is not a fix); retry after timeout
- a cross-row invariant (stock row and order row)

### V6. Uniqueness / write skew: N concurrent creates of one natural key → exactly one row, the rest a clean 409

- case and accent variants (`A@x.com` / `a@x.com`; `José` / `Jose` under an `_ai_ci` collation)
- a trailing space under PAD SPACE collations; NFC and NFD; zero-width characters
- re-create after soft delete (allowed → partial unique index); the same key in another tenant (allowed → tenant-scoped constraint)
- a NULL in one column of a composite key (`NULLS NOT DISTINCT`, Postgres ≥ 15)
- overlapping ranges (`EXCLUDE USING gist`, or Postgres 18 `WITHOUT OVERLAPS`: not SELECT-then-INSERT)

### V7. Missing transaction / partial write: fault injection

- a failure after each statement of the write
- the external call failing after the DB write (needs an outbox, not a try/catch)
- the worker killed mid-job and retried; nested services each opening their own transaction

### V8. Side effect inside a transaction: rollback emits nothing; the after-commit consumer sees committed data

- an email, webhook or message sent before commit, then rollback
- a job enqueued inside the transaction runs before commit and reads "not found"
- a cache invalidated before commit (the stale value is cached again)

### V9. Deadlock: 100 iterations of two opposite-order transactions, zero `40P01` / MySQL 1213

- a batch update over unsorted ids; parent and child inserts in different orders; cascade delete against child insert; upserts racing on two unique keys

### V10. Serialization failure without retry: force a `40001`; the operation still completes exactly once

- the retry wraps the whole transaction, not the failed statement; side effects fire once across retries; the retry is bounded with backoff
