# Proof oracles: data, writes (lost update, uniqueness, transactions, deadlock)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Run it on the real ORM against the real database engine, in a container. SQLite or an in-memory fake hides the race, the lock and the plan. Seed rows at the production growth class, not three. Settled questions: [`../precedents/data.md`](../precedents/data.md).

## Oracles

- **Invariant under concurrency** (V5, V6, V9, V10): After N barrier-synchronised operations a stated invariant holds
- **Constraint rejection** (V6, V20, V21): A raw write as the app role is rejected with the constraint's SQLSTATE
- **Fault injection** (V7, V8): Failing step k of a multi-step write leaves no partial state and no side effect

## Invariant under concurrency

**Fails first when:** after N concurrent operations the invariant breaks: more successes than
stock, a balance below zero, two rows for one natural key, a counter short by the lost updates.

```ts
await seedProduct({ id, stock: 10 });
const res = await Promise.all(Array.from({ length: 20 }, () =>
  app.inject({ method: 'POST', url: `/products/${id}/reserve`, payload: { qty: 1 } })));
const ok = res.filter(r => r.statusCode < 300).length;
const { stock } = await orm.em.fork().findOneOrFail(Product, id);
expect(ok).toBe(10);       // before the fix: more than 10
expect(stock).toBe(0);     // before the fix: above 0 (lost decrements) or below 0
```

Make the interleaving deterministic with a two-party latch between the read and the write (a spy on
the read that awaits the barrier), or step two raw connections by hand: c1 reads, c2 reads, c1
writes and commits, c2 writes and commits, assert the sum of both changes. For SQL-level proof,
Postgres's `isolationtester` runs a `.spec` of sessions, steps and permutations.

| Stack | Same shape |
|---|---|
| pytest + Django | `@pytest.mark.django_db(transaction=True)` (the default test transaction shares one connection); `ThreadPoolExecutor` over the client call; `connection.close()` at the end of each thread |
| Go | goroutines released by `close(start)` on a shared channel, joined with `sync.WaitGroup`, against the real DB |
| JUnit | `ExecutorService` + `CountDownLatch` start gate; no `@Transactional` on the test |
| RSpec | `self.use_transactional_tests = false` (or a truncation cleaner); threads inside `ActiveRecord::Base.connection_pool.with_connection` |
| PHPUnit | no in-process threads: step two PDO connections through the read and the write by hand, or fire parallel requests at a served instance |

## Fault injection

**Fails first when:** making step k of a multi-step write fail leaves a partial row, or a side
effect (email, webhook, queue message) fires for a transaction that rolled back.

| Stack | Shape |
|---|---|
| Jest/Vitest | `jest.spyOn(gateway, 'capture').mockRejectedValueOnce(new Error('boom'))`; call the use case; assert no order row, stock unchanged, nothing in the outbox |
| pytest | `with mock.patch.object(svc.gateway, "capture", side_effect=RuntimeError): …`; assert the same |
| Go | a fake implementing the dependency's interface that returns an error on call k |
| JUnit | `Mockito.doThrow(new RuntimeException()).when(gateway).capture(any())` |
| RSpec | `allow(gateway).to receive(:capture).and_raise(StandardError)` |
| PHPUnit | `$this->mock(Gateway::class, fn ($m) => $m->shouldReceive('capture')->andThrow(new RuntimeException()))` |

A database-level failure is a stronger variant: pre-insert a row that makes step k violate a
constraint, so the failure happens inside the transaction rather than in a mock.

## Class variants

### V5. Lost update (read-modify-write): invariant under concurrency

- the same endpoint × N; two endpoints on one counter (debit vs refund, redeem vs cancel)
- the same idempotency key replayed concurrently; two app processes (an in-process mutex is not a fix)
- retry-after-timeout; bulk vs single endpoint; a cross-row invariant (stock row + order row)

### V6. Uniqueness / write skew: N concurrent creates of one natural key → exactly one row, the rest a clean 409

- case and accent variants (`A@x.com` / `a@x.com`; `José` / `Jose` under an `_ai_ci` collation)
- trailing space under PAD SPACE collations; NFC vs NFD; zero-width characters
- re-create after soft delete (allowed → partial unique index); the same key in another tenant (allowed → tenant-scoped constraint)
- a NULL in one column of a composite key (`NULLS NOT DISTINCT`, Postgres ≥ 15)
- overlapping ranges (`EXCLUDE USING gist`, or Postgres 18 `WITHOUT OVERLAPS`: not SELECT-then-INSERT)

### V7. Missing transaction / partial write: fault injection

- a failure after each statement of the multi-step write
- the external call failing after the DB write (needs an outbox, not a try/catch)
- the worker killed mid-job and retried (idempotent re-run); nested services each opening their own transaction

### V8. Side effect inside a transaction: rollback emits nothing; the after-commit consumer sees committed data

- email, webhook or queue message sent before commit, then rollback
- a job enqueued inside the transaction runs before commit and reads "not found"
- a cache invalidated before commit (the stale value is re-cached)

### V9. Deadlock: 100 iterations of two opposite-order transactions, zero `40P01` / MySQL 1213

- batch update over unsorted ids; parent + child inserts in different orders; cascade delete vs child insert; upserts racing on two unique keys

### V10. Serialization failure without retry: force a `40001`; the operation still completes exactly once

- the retry wraps the whole transaction, not the failed statement; side effects fire once across retries; the retry is bounded with backoff
