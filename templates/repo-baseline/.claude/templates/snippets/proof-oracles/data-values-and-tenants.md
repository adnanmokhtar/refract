# Proof oracles: data, tenants and values (isolation, soft delete, money, time, connections)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Run it on the real ORM against the real database engine, in a container. SQLite or an in-memory fake hides the race, the lock and the plan. Seed rows at the production growth class, not three. Settled questions: [`../precedents/data.md`](../precedents/data.md).

## Oracles

- **Cross-tenant denial** (V16, V17): As tenant A, every path to tenant B's ids returns nothing and writes nothing
- **Value vectors** (V18, V19, V21): Fixed and property-based vectors on money, time and id boundaries give the specified result

## Cross-tenant denial

**Fails first when:** acting as tenant A, any path to tenant B's ids returns B's data or changes B's
rows.

| Stack | Shape |
|---|---|
| Jest/Vitest | `inject({ url: '/orders/' + idOfB, headers: authAs(A) })` → 404; the list as A contains no id of B; `PATCH` B's id as A → 404 and B's row unchanged |
| pytest · Go · JUnit · RSpec · PHPUnit | the same three requests through the stack's HTTP test client, with a two-tenant fixture |
| RLS (SQL) | as the **runtime** role: `BEGIN; SELECT set_config('app.tenant_id', '<A>', true); SELECT count(*) FROM orders WHERE tenant_id = '<B>';` → 0 |
| Pooler leak | after tenant A's transaction commits, a new transaction on the same pooled connection reads `current_setting('app.tenant_id', true)` → empty |

This class belongs to security when the security pack is installed (`refute-before-report.md § 9`).

## Value vectors

**Fails first when:** a fixed vector gives the wrong result. Money: `0.1 + 0.2`; `100.00 / 3` must
allocate back to `100.00`; 0-decimal (JPY) and 3-decimal (KWD, BHD) currencies; refunds and
negatives; amounts beyond 2^53 minor units in JS; JSON carries decimals as strings. Time: run the
suite under `TZ=Asia/Kolkata`, `America/St_Johns` and `Pacific/Chatham` with a database session zone
that differs from the app's; DST gap and overlap; 29 February; MySQL `TIMESTAMP` after 2038-01-19.
Property tests generate the rest: fast-check, Hypothesis, jqwik, Go fuzzing (`go test -fuzz`),
PHPUnit data providers, RSpec shared examples over a table.

## Class variants

### V16. Tenant isolation at the DB layer: cross-tenant denial

- read by id, list, search, count / aggregate, export, raw SQL; reach through a child table
- a background job or cron with no request tenant; admin impersonation
- insert or update with `tenant_id = B` (RLS `WITH CHECK`)
- a pooled connection reused after tenant A (session `SET` leaks; `SET LOCAL` does not)
- as the table owner (needs `FORCE ROW LEVEL SECURITY`); through a view without `security_invoker`; through a `SECURITY DEFINER` function
- the same email in two tenants; a composite FK that stops pointing at B's row; the anonymous API role

### V17. Soft delete: soft-delete a row, then every path hides it (except explicit admin and restore)

- list, get-by-id, count / aggregate, search index, export; a relation loaded from the parent; a raw-SQL join
- unique re-create after delete; FK children of the deleted row; restore; hard-delete / erasure job

### V18. Money / decimal: value vectors

- `0.1 + 0.2`; `1.005` under the business rounding rule (half-even vs half-up)
- 0-decimal and 3-decimal currencies; negatives and refunds; beyond 2^53 minor units in JS; `numeric(p,s)` overflow
- `100.00 / 3` allocates back to `100.00`; tax per line vs per invoice; FX rounding
- `Decimal` / `BigInt` serialised as strings; DB `SUM` equals the app's sum

### V19. Time: the suite under non-UTC `TZ` and a DB session zone that differs from the app's

- `Asia/Kolkata` (+05:30), `America/St_Johns` (−03:30), `Pacific/Chatham` (+12:45), `Australia/Lord_Howe` (30-minute DST)
- the DST gap and overlap; local vs UTC midnight bucketing; month end; 29 February
- MySQL `TIMESTAMP` beyond 2038-01-19; an inclusive `BETWEEN` upper bound
- future local events across a zone-rule change; `now()` is transaction start; JS `new Date('YYYY-MM-DD')` parses as UTC midnight

### V22. Connections and timeouts: deliberate slow or blocked work

- `pg_sleep` beyond `statement_timeout` → cancelled (`57014`)
- the pool exhausted by concurrent slow requests → an acquire timeout, not a hang
- an idle-in-transaction session killed by `idle_in_transaction_session_timeout`
- a transaction-mode pooler: session `SET`, advisory locks, `LISTEN`, named vs unnamed prepared statements
