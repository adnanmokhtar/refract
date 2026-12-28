---
name: api-versioning
description: "How to ship a breaking API change: choosing the scheme, where a version may live in code, and retiring an old one. Not for additions or an API with no clients yet."
kind: ai-pattern
pack: backend
---

# Pattern: API versioning

> **Hard rule:** no breaking change inside a live version. A break ships beside the old version, with a published end date, usage counted per client, and removal only after usage stays near zero past that date.

What counts as breaking: `api-contract.md` § Evolution rules.

## Choose the scheme once, in an ADR

| Scheme | Fits | Costs |
|---|---|---|
| Path, `/v1` | most teams; clients you can talk to | each break is a move you impose |
| Media type or header | clients that store links, heavy caching | easy to forget the header; `Vary` needed |
| Date pinned per client | public API, clients you cannot reach, several breaks a year | every old shape runs forever; an owner, a test per version, a support window |

Date pinning needs a pin stored per client, a header that overrides it for one call, and a chain of small pure functions that turn today's answer into the older one. One that reads the database cannot be trusted; none can undo a change of meaning. A webhook has its own pinned version.

**A missing version header means one fixed version, never "latest".**

## Where the version lives

Only in the handler layer: its request and response types and their mapping, over the same service. A version test inside a service, repository or job cannot be removed later. A database change is not a version change when both shapes can be mapped.

## Retiring a version

```
Deprecation: @1767225600                        RFC 9745: @ + epoch seconds
Sunset: Thu, 31 Dec 2026 23:59:59 GMT           RFC 8594: an HTTP date, not before Deprecation
Link: </v2/users>; rel="successor-version"
```

1. Announce, with these headers. 2. Count calls per client and contact those left. 3. Brownouts: a rising share of calls gets `503` with `Retry-After`, on an announced schedule that something really runs; never `410`, which caches keep. 4. Remove, then `410`. Public API: 12 months or more. Internal: 3 to 6. Partner: agreed.

Moving one route at a time to v2 is fine while an end date is written down; without one, mixed versions are the fault. GraphQL and gRPC (`@deprecated`, `reserved`) also wait for usage measured as zero.
