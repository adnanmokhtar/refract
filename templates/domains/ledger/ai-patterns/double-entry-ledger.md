---
name: double-entry-ledger
description: "Pattern: Double-entry ledger (immutable entries, balanced, idempotent, reconciled)"
kind: ai-pattern
---

# Pattern: Double-entry ledger (immutable entries, balanced, idempotent, reconciled)

For wallets, credits, payouts, fees and transfers: anything people hold and spend that must match an outside statement. A pass-through to a payment provider with no balance held: the payment domain.

- `postings`: tenant, idempotency key (unique with tenant), request hash, reference, `reverses_posting_id` (unique, so one posting is reversed once), `effective_at` apart from `created_at`, exchange rate, source and time.
- `ledger_entries`: posting, account, direction (+1 debit, -1 credit), `amount_minor BIGINT > 0`, currency. Insert only.
- `account_balances`: one row per account and currency with its limit, created together with the account, so there is always a row to lock.

**The database enforces** (Postgres): a deferred constraint trigger that sums legs per posting and currency at commit; a trigger that *raises* on UPDATE or DELETE of an entry, plus no such grant for the application role. `DO INSTEAD NOTHING` is worse than none: the edit reports success and does nothing.

## One posting, in one transaction

1. `INSERT INTO postings … ON CONFLICT (tenant_id, idempotency_key) DO NOTHING RETURNING id`. A second caller waits here until the first commits. No row: same hash gives the stored id, another hash is an error.
2. Lock every balance row of the legs with `ORDER BY account_id, currency FOR UPDATE`, filtered by tenant. A row missing means another tenant's account or the wrong currency.
3. Net the legs per account by its **normal side**: a debit *lowers* a customer's wallet, since you owe it. Check the limit under the lock, move the balance, insert the legs. A sign mistake here pays out money: test a debit-normal and a credit-normal account.

Under `SERIALIZABLE`, retry the whole transaction on a serialization failure.

## The rest

- **Correct** by posting the original legs with directions flipped, then the right posting.
- **Exchange** USD to EUR takes four legs: USD out of the wallet into USD clearing, EUR out of EUR clearing into the wallet.
- **Split** by whole units and give the leftover units by a written rule.
- **Compare** cached balances with entries in *one* snapshot (one statement, or repeatable read); two reads report differences that are only postings in between. Compare with the provider at the same cut-off. Alert, never repair: writing the difference in hides its cause.
- **A deleted user or tenant**: keep the entries, mask the person.

Prove: fifty debits at once on a balance that covers one; the same key twice, together and later, and with another amount; the process killed between legs; `UPDATE ledger_entries` by SQL gives an error.
