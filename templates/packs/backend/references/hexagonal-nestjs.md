# Hexagonal and DDD in NestJS

Use it only where the project has this layout; the framework side is `nestjs.md`.

| Layer | May import | Holds |
|---|---|---|
| `domain/` | nothing | aggregates, value objects, events, `DomainError` with a stable `code` |
| `application/` | domain | ports, use cases named `<Verb><Noun>UseCase`, event handlers |
| `infrastructure/` | domain, application | one adapter per file, `<technology>.<port-name>.ts`, with its mapper |
| `interface/` | application | controllers, webhooks |

What goes wrong:

- **A port that speaks ORM**: `FindManyOptions`, an entity or an SDK type in its signature. Paging too: `page(query: PageQuery): Promise<Page<Domain>>`, cursor and limit in, `{ items, nextCursor, hasMore }` out; the SQL and the `limit + 1` stay in the adapter.
- **HTTP matters below the interface layer**: status, `ETag`, `202`, limits, streams.
- **Events sent before the aggregate is saved.** They go out after the commit, through an outbox row when they must not be lost, and a handler may run twice.
- **A rule in the use case** that belongs to the aggregate: a second caller will miss it.
- **A framework decorator** (`@Injectable`, `@Inject`) in `domain/` or in a framework-free `application/`: wire with `useFactory`.

Tests: domain with no doubles, use cases with fake ports, adapters on the real database engine, interface end to end.
