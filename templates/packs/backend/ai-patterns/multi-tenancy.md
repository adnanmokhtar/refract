---
name: multi-tenancy
kind: pattern
pack: backend
---

# Pattern: Multi-tenancy

> **Hard rule:** the tenant is found once, at the edge, from something the caller cannot forge, and every query, key, job and event is scoped by construction. One leak is a security incident.

**First say where isolation lives.** Rows with a `tenant_id`: all of this page. A schema or a database per tenant: isolation is in the connection, so check that a pooled connection is bound again for each request; row filters add nothing. Shared tables (countries, plans, the tenant list): not tenant data.

## Resolution chain

In the project's own order: host · path · a support user's claim inside the verified login (never a bare `X-Tenant-Id`) · API key · a webhook's account id, after its signature was checked. One resolver, stored in the request's context.

## By construction

```ts
abstract class TenantRepository<T> {
  protected scope(qb: QueryBuilder<T>) {
    return qb.andWhere(`${qb.alias}.tenant_id = :t`, { t: TenantContext.get().tenantId });
  }
}
await TenantContext.run(job.tenantId, () => handle(job));     // every job, consumer and webhook
```

- The data layer reads the context; a service may take a scope the resolver made. Never the body, query, path or a header.
- Raw SQL writes the filter itself. Row-level security beneath it, where the database has it.
- Keys: `tenant:<id>:…` from one helper. Events carry the tenant in their metadata.
- **Going round the filter** only for shared data, with a comment that names it; unexplained, it blocks the merge. Reports across tenants have their own audited path.
- A write is scoped like a read, and a record named in the request must belong to the tenant.

**The test that catches it:** rows for A and B; as A, list, read, change and delete B's: nothing found, nothing changed.

## Detectors

1 the tenant read from the request · 2 a query with no filter · 3 an unexplained bypass · 4 a job or consumer that sets no context · 5 a key with no tenant · 6 a join or foreign key across tenants (needs the schema; say it was checked). Chasing a leak: `debug-tenant`.
