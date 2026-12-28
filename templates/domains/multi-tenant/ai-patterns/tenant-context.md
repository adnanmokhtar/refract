---
name: tenant-context
description: "Pattern: Multi-Tenancy (Request-Scoped Context)"
kind: ai-pattern
---

# Pattern: Multi-Tenancy (Request-Scoped Context)

Where the tenant comes from, and how it reaches every layer. How queries use it: `ai/patterns/tenant-data-access.md`. Pages before a tenant is known (sign-in, sign-up) run with no context, and tenant repositories refuse to work there.

Decide it once, at the edge. The first line that applies wins, and the order is written down.

| Source | Trust it when |
|---|---|
| Session or access token | always: you signed it. Check that the membership still stands |
| API key | the key's own row names the tenant |
| Webhook | the signature is verified first, then the provider's account id is looked up in your table |
| Host name | public pages. For a signed-in user it only *selects*: membership is checked |
| Header or path from a tenant switcher | the same: a choice among tenants the user belongs to |
| Job or event | the envelope written by your own producer, never a field inside the payload |

- **The holder** is the platform's request-local storage, frozen. `get()` with nothing in it throws: never a default, never "all".
- **HTTP** enters it after authentication, before any handler. **The queue** has one producer wrapper that writes the envelope and one consumer wrapper that reads it, and stops for a suspended or gone tenant. **A schedule** queues one run per tenant, so one failure does not stop the rest.
- **Keys**: `buildKey('products', id)` gives `tenant:<id>:products:<id>`. Leaving the prefix out takes an explicit `global: true` with a comment saying why the data is the same for everyone. The clearing call uses the same helper, or it clears nothing.
- **Events** carry ids; one that lists several tenants becomes one event for each.

**Where it gets lost**: a callback kept from another request (pooled connections, batch loaders, event emitters made at start-up); work left running after the response; retries, dead-letter replays and jobs queued before the envelope existed; a test helper that always sets a tenant, hiding the missing one.

Prove: with no context any tenant repository throws; A's user with B's subdomain or header is not found; two requests at once for A and B with a delay inside see only their own; a replayed job runs as its original tenant.
