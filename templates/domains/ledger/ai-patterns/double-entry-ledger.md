---
name: double-entry-ledger
description: "Pattern: Double-entry ledger (immutable entries, balanced, idempotent, reconciled)"
kind: ai-pattern
---

# Pattern: Double-entry ledger (immutable entries, balanced, idempotent, reconciled)

**Use it** for wallets, credits, store value, payouts, fees and transfers: anything people hold and spend that must match an outside statement.

**Not** for a pass-through to a payment provider where you never hold a balance (payment domain), counters with no money meaning, or reports (they read the ledger, they never post).

## Shape

- `postings`: tenant, idempotency key (unique with tenant), request hash, reference, `reverses_posting_id` (unique, so one posting is reversed once), `effective_at`, exchange rate, source and time.
- `ledger_entries`: posting, account, direction (+1 debit, -1 credit), `amount_minor BIGINT > 0`, currency. Insert only.
- `account_balances`: one row per account and currency, changed in the posting's transaction, created together with the account so there is always a row to lock.

**What the database enforces** (Postgres): a deferred constraint trigger that sums legs per posting and currency at commit; a trigger that *raises* on UPDATE or DELETE of an entry, plus no such grant for the application role. A `DO INSTEAD NOTHING` rule is worse than none: the edit reports success and does nothing.

## Example: one posting, safe under retry and concurrency

Adapt to the project's own transaction helper and Money type.

```ts
async function post(p: Posting): Promise<{ id: string; replayed: boolean }> {
  assertBalanced(p.legs); // two or more legs; sum(direction * minor) = 0n for each currency
  return db.tx(async (tx) => {
    // The unique key decides. A second caller waits here until the first commits.
    const row = await tx.one(
      `INSERT INTO postings (tenant_id, idempotency_key, request_hash, reference)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (tenant_id, idempotency_key) DO NOTHING RETURNING id`,
      [p.tenantId, p.key, hash(p), p.reference]);
    if (!row) return replay(tx, p); // same hash: the stored id; another hash: error

    // Lock every account, always in the same order, and only this tenant's.
    const ids = [...new Set(p.legs.map((l) => l.accountId))].sort();
    const accounts = await tx.many(
      `SELECT account_id, currency, balance_minor, min_balance_minor FROM account_balances
        WHERE tenant_id = $1 AND account_id = ANY($2)
        ORDER BY account_id, currency FOR UPDATE`, [p.tenantId, ids]);
    assertAllFound(accounts, p.legs); // missing: another tenant's account or the wrong currency

    // Signed by each account's normal side: a debit LOWERS a customer's wallet (you owe it).
    for (const [acc, delta] of netByNormalSide(p.legs)) { // checked under the lock
      const b = find(accounts, acc);
      if (b.min_balance_minor !== null && b.balance_minor + delta < b.min_balance_minor)
        throw new InsufficientFunds(acc.accountId);
      await tx.query(
        `UPDATE account_balances SET balance_minor = balance_minor + $3
          WHERE account_id = $1 AND currency = $2`, [acc.accountId, acc.currency, delta]);
    }
    await insertLegs(tx, row.id, p);
    return { id: row.id, replayed: false };
  });
}
```

A sign mistake in `netByNormalSide` pays out money: test a debit-normal and a credit-normal account.

## The rest

- **Correct** by posting the original legs with directions flipped, then the right posting. The original stays.
- **Exchange** USD to EUR takes four legs: USD out of the wallet into USD clearing, EUR out of EUR clearing into the wallet. Two legs in two currencies cannot balance.
- **Split** an amount by whole units and give the leftover units by a written rule, so parts equal the whole.
- **Compare** cached balances with entries in *one* snapshot (one statement, or a repeatable-read transaction); two separate reads report differences that are only postings in between. Compare with the provider at the same cut-off time. Alert, never repair.

## Prove it

- Fifty debits at once on a balance that covers one: one succeeds, balance never below its limit.
- The same key twice, together and later: one posting. The same key with another amount: refused.
- Kill the process between legs: nothing was written.
- Post, reverse: every account is back where it was.
- `UPDATE ledger_entries` by SQL: an error.
