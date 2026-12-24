# Proof oracles: business, ledger, records and reports

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

**Read the rule before the code**: the money policy, tax policy, ledger list, metric definition, lifecycle graph or route pairs. A rule with no source is `UNDECLARED`: `/business-fix` stops for the owner's decision, never a guess. Family **S** is a static fact with both ends, **P** a property test, **G** a golden file, **D** a database probe, **T** a tool exit, **R** a provider replay in test mode, **L** a live walk on a non-production environment.

- Drive the real path on the project's own database engine. A trigger, a `numeric` or a deferred constraint does not exist in a mock.
- A direct-SQL probe runs on a scratch database or inside `BEGIN; … ROLLBACK;`, never a shared or production one.
- **Money is compared exactly, in minor units.** `toBeCloseTo` or `abs(a - b) < 0.01` is the defect itself.
- A golden file is written before the fix and never regenerated in the change that fixes the code.
- An authority's preprod or a provider without credentials is `NOT-RUN (auth)`; live keys are never used.

Settled questions: [`../precedents/business.md`](../precedents/business.md).

## Harnesses

- **Policy corpus and properties** (V450–V453, V456, V458, V461, V463, V466, V475, V477): the
  property library already in the lockfile (fast-check 4.10.2 `fc.property` / `fc.commands`,
  Hypothesis 6.170.1 `@given` / `RuleBasedStateMachine`, jqwik, rapid 1.3.0); never added without
  asking (jqwik ≥ 1.10 mentions an "Anti-AI Usage Clause": read it before generating jqwik code).
  The tie corpus and the exponent list are fixed inputs, not generated ones. Money generators produce
  integer minor units with the currency's exponent from ISO 4217 (0 for JPY / KRW, 3 for KWD / BHD /
  OMR).
- **Golden files** (V454, V457–V459, V464, V467, V469–V473, V479): JSON, CSV or XML under the test
  directory, written from the rule (the policy row, the authority's worked example, a hand
  computation), committed with the failing test, compared exactly. A golden report day seeds the
  edge rows each variant names; a golden ledger lists `(entry, account, currency, amount)` tuples per
  scenario.
- **Database probes** (V460, V463–V466, V468, V481, V482): a testcontainer or the CI database service
  of the project's engine, migrated to head; each probe in a transaction rolled back after the
  assertion, or a throwaway schema. A deferred constraint is proven by a `COMMIT` that fails, not by
  the insert.
- **Replays and clocks** (V455, V465, V476): recorded webhook payloads replayed through the real
  handler duplicated and shuffled; `stripe events resend` and Stripe test clocks only in a test-mode
  sandbox with the project's test key (`NOT-RUN (auth)` without one; never a live key).

## Class variants

### V463. Balanced posting (`ledger-scan` §1, §5)

- **Proof**: the balance property per (entry, currency) over generated postings; a direct-SQL unbalanced insert is rejected at COMMIT; per-currency sums are zero after an FX scenario
- the posting function; admin adjustments; backfills; imports with historical dates; FX legs; fees; payouts; disputes; a raw insert from a second service
- pass: per (entry, currency) Σ debits = Σ credits, and the direct-SQL unbalanced insert fails at COMMIT (a deferred balance trigger or a ledger engine is the control, § 10)

### V464. Append-only (`ledger-scan` §2)

- **Proof**: with a trigger or a revoked UPDATE / DELETE on the line table, the suite stays green; a correction scenario's golden diff adds rows only
- update or delete of amount, account, currency, direction or posting date; soft delete on entries; `updated_at` on entries
- pass: the suite is green with UPDATE / DELETE refused (an update of `memo`, `reconciled_at`, `exported_at` is the control, § 11)

### V465. Idempotent posting (`ledger-scan` §3)

- **Proof**: the same cause delivered N times, sequentially and concurrently, posts one entry set
- a webhook redelivered; a consumer retried; a cron re-run; two workers on one cause; a key generated at retry time
- pass: one entry set per cause (a unique source key with `ON CONFLICT DO NOTHING` is the control, § 12)

### V466. Cache equals the fold (`ledger-scan` §4)

- **Proof**: for generated sequences, the cached balance equals Σ entries per account and currency; a crash between the two writes is found by the sweep
- every cache writer, including another service; a crash between the ledger insert and the cache write
- pass: cache = Σ entries; the sweep reports an injected drift (a cache written in the posting transaction with a sweep is the control, § 13)

### V467. Provider reconciliation (`ledger-scan` §6)

- **Proof**: a golden provider export for a day matches the ledger row for row; clearing nets to zero
- payments, refunds, fees, payouts, disputes, carrier cash-on-delivery; a missing and a duplicated provider row
- pass: every provider row matched; clearing nets to zero (reconciliation in a documented external tool is the control)

### V468. Records of fact (`ledger-scan` §8, §9, §10)

- **Records survive deletion**: deleting a seeded user and a seeded tenant keeps orders, invoices and ledger rows (pseudonymised); seeded aged rows per record kind survive the purge until their cited period; erasing a subject removes PII from mutable tables and keeps the invoice snapshot
- delete-account, tenant offboarding (`DROP SCHEMA` per tenant), purge crons, the anonymiser, backups and exports
- pass: records kept for their cited period, PII gone from mutable tables, invoice snapshots intact (unissued drafts deleted is the control, § 15, § 17)

### V469. Golden report dataset (`report-scan` §1, §5)

- **Proof**: two child rows per parent, an odd count, a zero-denominator group and unequal group sizes: the real query returns the hand totals and rates
- every dashboard and report query, ORM aggregate, export, scheduled report, dbt model; integer division; `NULL` sums; average of averages
- pass: hand totals and rates reproduced (a pre-aggregated CTE, `distinct on` or a primary-key join is the control, § 18)

### V470. One figure, stable history, books (`report-scan` §2, §6, §7)

- **Proof**: every site that computes a named metric returns the same figure on the golden day; a closed period's figure does not move when a row's status changes later; the figure equals the books' total for the day
- every site that names the metric (dashboard, export, email digest, admin report); a status change after the period closes; the books for the day
- pass: one figure everywhere, closed periods stable, equal to the books (two differently named metrics, and a snapshot metric that says so, are the control, § 19)

### V471. Business day (`report-scan` §8)

- **Proof**: rows at 23:30 and 00:30 local time and on a DST change date land on the business day in every bucket, cutoff and daily limit
- report buckets, cutoffs, daily limits, coupon expiry, billing day, payout day; a tenant off UTC; a DST date
- pass: each row lands on its business day everywhere (a documented UTC day for a single-zone business is the control, § 20)

### V472. Currency sums (`report-scan` §4)

- **Proof**: a golden set with two currencies returns per-currency totals, or a converted total equal to the hand conversion at the stored rates
- revenue, payouts, balances, commissions, refunds; a converted total
- pass: per-currency totals or a correct conversion (single currency, documented, is the control, § 6)

### V473. Exclusions (`report-scan` §3)

- **Proof**: a golden day with one cancelled, refunded, test, sandbox and soft-deleted row each: the figure does not move
- cancelled, refunded, test, sandbox (`livemode = false`), soft-deleted, internal accounts
- pass: the figure ignores what its definition excludes (a definition that includes them on purpose is the control)

### V479. Business-day table (`report-scan` §9)

- **Proof**: a decision table per region across a weekend and a public holiday yields the declared due date, settlement day or SLA end
- SLA, settlement T+n, due dates, payout day; a Friday–Saturday weekend; a public holiday; a year boundary
- pass: the table matches per region (a maintained calendar is the control, § 37)

### V481. Invariant per writer (`ledger-scan` §11, §12)

- services, bulk updates (`update_all`, `QuerySet.update`, `updateMany`), raw SQL, imports, admin panels, a second service
- pass: every writer rejected at the boundary (a clearing, liquidity or provider-receivable account going negative is the control, § 14)
