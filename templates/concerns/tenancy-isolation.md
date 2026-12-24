---
name: tenancy-isolation
description: Cross-cutting tenant-scoping rules; every read and write carries the tenant anchor, on every surface
kind: rule
concern: C12
---

# Tenancy Isolation

## Hard rule

Only when the project is multi-tenant; then on every surface. Every read and write carries the tenant, taken from the signed-in context and never from client input. If a query can be written without it, one will be: "developers remember" is the finding.

**Report a ratio, not a yes.** `ai/` records isolation as, for example, `partial 117/242`. A review says how many entity files are covered and lists the rest; without the ratio nothing was reviewed.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `event-sourced` | a projection rebuilt without the tenant filter mixes tenants |
| `i18n` | one tenant's own wording shown to another |
| `moderation` | moderators see other tenants' reports; a ban applied everywhere |
| `payment` | one provider account for all, so refunds and disputes have no owner; a webhook mapped to the wrong tenant |
| `scheduling` | conflicts worked out across tenants reveal booked times; invites expose attendees |
| `streaming-delivery` | one signing key: tenant A's link plays tenant B's video |
| `subscriptions` | rights looked up by user alone, so two tenants' plans add up |
| `workflow` | a transition or approval on a row fetched without its tenant |

**N/A, with the reason**

| Surface | Reason |
|---|---|
| `rate-limiting` | its own domain rule already asks for tenant keys |

## The usual miss, by kind of project

- **`server`**: one job or report without the filter
- **`browser`**: a tenant id in the URL. Report "the server accepts it", never "scope it on the client"
- **`mobile`**: cached data survives an account switch
- **`cli`**: the profile defaults to the last tenant used

## Fixes

Scope in the repository · take the tenant from context · one signing key per tenant · filter projections · report the ratio.
