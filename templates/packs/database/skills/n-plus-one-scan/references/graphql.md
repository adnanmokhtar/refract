# GraphQL, tRPC: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): a field resolver per parent that calls a repository
- Fix primitive: a **request-scoped** DataLoader (never a module singleton, which leaks rows across requests); graphql-batch; Spring `@BatchMapping`
- Query counter for the proof test: statements per operation. A tRPC procedure is an endpoint: §2 applies inside it

## Query shape
- Read with no cap (§1): `first:` / `limit:` argument with no server maximum
- Cap + keyset primitive (§1, §2, §8): a clamped `first`, cursor `after`
- Projection (§3): the selection set
- Existence (§6): a `totalCount` resolved for every page is §6
