---
name: tenant-data-access
description: "Pattern: Tenant isolation (shared-DB, row-level)"
kind: ai-pattern
---

# Pattern: Tenant isolation (shared-DB, row-level)

How data access applies the tenant found by `ai/patterns/tenant-context.md`. Layers under the app (row policies, a schema or database each) and how they fail without a sound: the security pack.

**Use it** when tenants share tables.

**Not** when each tenant has its own database or schema: there the risk is a pooled connection that did not switch. Global tables stay out of the scoped base.

## Example: the filter in one place

```ts
export abstract class TenantRepository<T extends { tenantId: string }> {
  protected constructor(private readonly table: Table<T>) {}
  private where(extra: Where<T>) {
    return { ...extra, tenantId: TenantContext.get().id }; // last, so a caller cannot override it
  }
  find(id: string)                  { return this.table.findOne(this.where({ id })); }
  list(filter: Where<T>, page: Page) { return this.table.findMany(this.where(filter), page); }
  insert(row: Omit<T, 'tenantId'>)  { return this.table.insert({ ...row, tenantId: TenantContext.get().id }); }
  async update(id: string, patch: Partial<Omit<T, 'tenantId' | 'id'>>) {
    const n = await this.table.update(this.where({ id }), this.where(patch)); // a tenantId in the body cannot move the row
    if (n === 0) throw new NotFound(); // another tenant's row looks like no row
  }
}
```

The raw table stays private, so a new method cannot forget the filter. The test that proves it:

```ts
it('neither reads nor changes another tenant’s rows', async () => {
  const [a, b] = [await seedTenant(), await seedTenant()];
  const foreign = await seedProduct(b);
  await TenantContext.run(a, async () => {
    expect(await repo.list({}, firstPage)).toEqual([]);
    expect(await repo.find(foreign.id)).toBeNull();
    await expect(repo.update(foreign.id, { name: 'x' })).rejects.toThrow(NotFound);
  });
});
```

## Schema

```sql
CREATE TABLE order_items (
  id        uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES tenants(id) ON DELETE CASCADE, -- RESTRICT on ledger, audit, events
  order_id  uuid NOT NULL,
  sku       text NOT NULL,
  UNIQUE (tenant_id, id),
  UNIQUE (tenant_id, order_id, sku),
  FOREIGN KEY (tenant_id, order_id) REFERENCES orders (tenant_id, id) -- never another tenant's order
);
```

## Where the filter does not reach

Check each for your ORM and version: raw SQL and builders, `upsert`, bulk update and delete, relation loads and joins, `count` and aggregates, views, database functions, a second connection for reports, the search index, exports. Write the tenant there by hand, and test it.

## Across tenants on purpose

`*.admin-repository.*`, injected only into the admin module, behind a platform role, each call in the audit log. Sharing a record between two tenants is its own table (`owner_tenant_id`, `guest_tenant_id`, rights), read by its own checked path.
