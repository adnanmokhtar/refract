---
name: tenant-context
description: "Pattern: Multi-Tenancy (Request-Scoped Context)"
kind: ai-pattern
---

# Pattern: Multi-Tenancy (Request-Scoped Context)

Where the tenant comes from, and how it reaches every layer. How queries use it: `ai/patterns/tenant-data-access.md`.

**Use it** when several customers share an app, whatever the database layout.

**Not** for one customer per deployment, or for pages before a tenant is known (sign-in, sign-up): those run with no context, and tenant repositories refuse to work there.

## Finding the tenant

Decide it once, at the edge. The first line that applies wins, and the order is written down.

| Source | Trust it when |
|---|---|
| Session or access token | always: you signed it. Check that the membership still stands |
| API key | the key's own row names the tenant |
| Webhook | the signature is verified first, then the provider's account id is looked up in your table |
| Host name | public pages. For a signed-in user it only *selects*: membership is checked |
| Header or path from a tenant switcher | the same: a choice among tenants the user belongs to |
| Job or event | the envelope written by your own producer, never a field inside the payload |

## Example: one context, entered at every door

```ts
const als = new AsyncLocalStorage<Readonly<Tenant>>();

export const TenantContext = {
  run<T>(tenant: Tenant, fn: () => Promise<T>): Promise<T> {
    return als.run(Object.freeze({ ...tenant }), fn);
  },
  get(): Readonly<Tenant> {
    const t = als.getStore();
    if (!t) throw new TenantContextMissing(); // never a default, never "all"
    return t;
  },
};

// HTTP: after authentication, before any handler
app.use(async (req, _res, next) => {
  const tenant = await resolveTenant(req);    // table above; membership checked
  if (!tenant) return next(new NotFound());
  TenantContext.run(tenant, async () => next());
});

// Queue: the producer's wrapper writes the envelope, the consumer's wrapper reads it
const enqueue = (name: string, payload: object) =>
  queue.add(name, { meta: { tenantId: TenantContext.get().id }, payload });

worker.process(async (job) => {
  const tenant = await tenants.active(job.data.meta.tenantId); // suspended or gone: stop here
  return TenantContext.run(tenant, () => dispatch(job.name, job.data.payload));
});

// Schedule: one run per tenant, so one failure does not stop the rest
for (const t of await tenants.listActive()) await enqueueFor(t, 'daily-report');
```

## Keys

`buildKey('products', id)` gives `tenant:<id>:products:<id>`. Leaving the prefix out takes an explicit `global: true` with a comment saying why the data is the same for everyone. The clearing call uses the same helper, or it clears nothing.

## Events

The payload carries ids; the receiver loads them inside the context. An event that lists several tenants becomes one event for each.

## Where the context gets lost

- A callback kept from another request: pooled connections, batch loaders and event emitters made at start-up.
- Work left running after the response.
- Retries, dead-letter replays and jobs queued before the envelope existed.
- A test helper that always sets a tenant, hiding the missing one.

## Prove it

- With no context, any tenant repository throws.
- A's user with B's subdomain or header: not found.
- Two requests at once for A and B, with a delay inside: each sees only its own.
- A replayed job runs as its original tenant.
