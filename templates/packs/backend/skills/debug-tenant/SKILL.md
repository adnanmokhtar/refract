---
name: debug-tenant
description: "Finds why one customer or tenant sees another's data, or cannot see their own: follows the request from tenant resolution to query, connection, cache and event, and names the line or session state that broke."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# debug-tenant

Each step needs a value you saw, not "probably the cache". Reads only; run queries on local or staging, and mask personal data. A confirmed leak is a security incident: say so at once.

## 1. How does this project separate tenants?

Answer first; the right verdict for one is wrong for another. A project can use two: walk both.

| Way | Signs | Then read |
|---|---|---|
| A filter in code | a repository base or query scope that adds `tenant_id`; no row policies | 2, 3A, 4, 5 |
| Postgres row policies | `ENABLE ROW LEVEL SECURITY`, `CREATE POLICY`, `set_config(…)` at the start of a request | 2, 3B, 4, 5 |
| A schema or a database for each tenant | `SET search_path` for each request; the connection chosen by tenant | 2, 3C, 4, 5 |

## 2. The request

Repeat it with its user, tenant and correlation id (`endpoint-test-method`, `log-tail-method`). Which tenant did the code resolve, from what (session, domain, key, header), and was it stored for this request? A client header must never decide it.

## 3A. A filter in code

Print the SQL that ran. No tenant condition: that is the bug. Common reasons: raw SQL, a join, an aggregate, a method that skips the base class, a job with no tenant set.

## 3B. Row policies

SQL with no `tenant_id` is correct here. Read these, in the same transaction:

```sql
SELECT current_setting('app.tenant_id', true);                                    -- NULL: rows go missing, not a leak
SELECT current_user, rolsuper, rolbypassrls FROM pg_roles WHERE rolname = current_user;   -- either true: no policy applies
SELECT relrowsecurity, relforcerowsecurity, pg_get_userbyid(relowner) FROM pg_class WHERE relname = '<table>';
SELECT polname, polcmd, pg_get_expr(polqual, polrelid), pg_get_expr(polwithcheck, polrelid)
  FROM pg_policy WHERE polrelid = '<table>'::regclass;
```

- Not enabled: every row shows. The app connects as the table's owner and `FORCE` is off: enabled, and enforced on nobody.
- A plain `SET` outlives the request; only `SET LOCAL` or `set_config(…, true)` ends with the transaction.
- No policy for this command: rows go missing. `WITH CHECK (true)`: a write can move a row to another tenant.

## 3C. Schema or database

On the connection that ran the query: `SELECT current_schema(), current_database(), current_setting('search_path')`. A shared schema after the tenant's serves its table when the tenant's is missing: were the migrations run there?

## 4. The connection

The code can be right and the connection wrong; a leak that comes only under load is usually here. Was it taken before the tenant was set? A pooler in transaction mode passes a session setting to the next client. Is the state cleared on return?

## 5. Cache, events, jobs

Does the key hold the tenant, the page cache or CDN's key or `Vary` who asked? Does a value in process memory outlive the request? Does the message carry its tenant, and does the handler run inside it?

## Output

```
TENANT LEAK | MISSING DATA: <route>  tenant <A>  correlation <id>
Separation: <way>
Cause: <path:line | session state: value seen>
Why: <one line>
Also here: <every other place with the same shape>
Fix: <at the shared part>   Test: <tenant B asks for tenant A's row → 404>
Unread: <step and why>
```

Not finished without a test that fails on today's code, and without the search for the same shape elsewhere. Hand the finding to `/security-audit`, the fix to `/fix-bug`.
