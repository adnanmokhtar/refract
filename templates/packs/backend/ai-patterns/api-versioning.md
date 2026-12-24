---
name: api-versioning
description: "Pattern: API Versioning"
kind: ai-pattern
pack: backend
---

# Pattern: API versioning

> **Hard rule:** no breaking change inside a live version. A break ships beside the old version, with a published end date, usage counted per client, and removal only after usage stays near zero past that date.

What counts as breaking: `api-contract.md` § Evolution rules. **Not for** additions, or an API with no clients yet.

## Choose the scheme once, in an ADR

| Scheme | Fits | Costs |
|---|---|---|
| Path, `/v1` | most teams; clients you can talk to | each break is a move you impose; one resource has two addresses |
| Media type or header | clients that store links, heavy caching | easy to forget the header; `Vary` needed |
| Date pinned per client | public API, many clients you cannot reach, several breaks a year | every old shape runs forever; needs an owner, a test per version and a support window |

Date pinning needs all three parts: a pin stored per client, a header that overrides it for one call, and a chain of small pure functions that turn today's answer into the older one. A function in that chain that reads the database cannot be trusted. It cannot undo a change of meaning. A webhook has its own pinned version.

**A missing version header means one fixed version, never "latest".**

## Where the version lives

Only in the handler layer: its request and response types and their mapping. A version test inside a service, repository or job cannot be removed later.

```ts
@Controller('v1/users')
export class UsersV1Controller {
  @Get(':id') async one(@Param('id') id: string, @Res({ passthrough: true }) res: Reply) {
    res.header('Deprecation', '@1767225600');                       // RFC 9745: @ + epoch seconds
    res.header('Sunset', 'Thu, 31 Dec 2026 23:59:59 GMT');          // RFC 8594: HTTP date, not before it
    res.header('Link', '</v2/users>; rel="successor-version"');
    return toUserV1(await this.users.getOrThrow(id));               // same service as v2
  }
}
```

A database change is not a version change when both shapes can be mapped: add columns, write both, backfill, drop.

## Retiring a version

1. Announce, with the headers above. 2. Count calls per client and contact those left. 3. Brownouts: a rising share of calls gets `503` with `Retry-After`, on an announced schedule; never `410`, which caches keep. 4. Remove, then `410`. Public API: 12 months or more. Internal: 3 to 6. Partner: agreed.

Moving one route at a time to v2 is fine while an end date is written down; without one, mixed versions are the fault. GraphQL and gRPC have their own rules (`@deprecated`, `reserved`); "usage measured as zero before removal" holds there too.

## Detectors

1 a break inside a live version · 2 two versions and no `Deprecation` and `Sunset` · 3 deprecated with no date or no usage count · 4 mixed versions with no end date · 5 a brownout with a cacheable status · 6 a planned brownout nothing implements · 7 a missing header read as "latest" · 8 a version test below the handler.
