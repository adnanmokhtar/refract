---
name: tenant-data-access
description: "Pattern: Tenant isolation (shared-DB, row-level)"
kind: ai-pattern
---

# Pattern: Tenant isolation (shared-DB, row-level)

How data access applies the tenant found by `ai/patterns/tenant-context.md`. Layers under the app (row policies, a schema or database each) and how they fail without a sound: the security pack. With a database per tenant, the risk is a pooled connection that did not switch.

**A base repository** keeps the raw table private, so a new method cannot forget the filter, and:

- builds the condition with `tenantId` **last**, so a caller cannot override it;
- on update, spreads `tenantId` over the patch too: a `tenantId` in the body cannot move the row;
- treats zero rows as not found: another tenant's row looks like no row.

```sql
CREATE TABLE order_items (
  id        uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES tenants(id) ON DELETE CASCADE, -- RESTRICT on ledger, audit, events: offboarding destroys their key
  order_id  uuid NOT NULL,
  sku       text NOT NULL,
  UNIQUE (tenant_id, id),
  UNIQUE (tenant_id, order_id, sku),                                 -- a global one tells B that A has it
  FOREIGN KEY (tenant_id, order_id) REFERENCES orders (tenant_id, id) -- never another tenant's order
);
```

**Where the filter does not reach**, to check for your ORM and version: raw SQL and builders, `upsert`, bulk update and delete, relation loads and joins, `count` and aggregates, views, database functions, a second connection for reports, the search index, exports. Write the tenant there by hand, and test it.

**The test**: seed A and B; as A, list is empty, B's id finds nothing, and an update of it is refused.

**Across tenants on purpose**: `*.admin-repository.*`, injected only into the admin module, behind a platform role, each call in the audit log. A record shared by two tenants is its own table (`owner_tenant_id`, `guest_tenant_id`, rights), read by its own checked path. Global tables (countries, currencies) stay out of the scoped base, on a written list.
