# Spring Boot

What Jackson, Bean Validation, `Pageable` and `@Scheduled` do by default: `references/jvm-dotnet.md` of each detector. Boot 3 is `jakarta.*`; Boot 4 brings Framework 7 and Jackson 3 (`tools.jackson.*`), whose defaults differ: read the version.

- **Proxies**: `@Transactional`, `@Async`, `@Cacheable` and `@PreAuthorize` do nothing when a method of the same bean calls the annotated one, or when it is private. `@Transactional` rolls back on unchecked exceptions only, unless `rollbackFor`.
- **Open session in view** is on by default (`spring.jpa.open-in-view`): lazy relations load while the JSON is written, one query each, and the connection is held until the end. Turn it off and fetch with `@EntityGraph`, `JOIN FETCH` or a projection. `JOIN FETCH` of a collection with a page reads all rows and pages in memory.
- `@Version` conflicts throw `OptimisticLockingFailureException`: map it to 412 or 409, not 500. `@Modifying` queries skip the version and leave the loaded entities stale.
- An event listener that calls out is `@TransactionalEventListener(phase = AFTER_COMMIT)`; a write inside it needs its own new transaction.
- **Errors**: one `@RestControllerAdvice` extending `ResponseEntityExceptionHandler`; `ProblemDetail` is built in (`spring.mvc.problemdetails.enabled`). Security's 401 and 403 leave from the filter chain, not the advice: set `AuthenticationEntryPoint` and `AccessDeniedHandler`.
- **Clients**: `RestClient` or `WebClient`; set connect and read timeouts, there may be none.
- **Virtual threads** (`spring.threads.virtual.enabled`): the connection pool becomes the only limit on concurrent queries.
- **Limits**: Bucket4j with a shared `ProxyManager`; Resilience4j's `RateLimiter` counts in one process.
- **Conditional**: `ShallowEtagHeaderFilter` answers 304 but still runs the whole handler; `ResponseEntity.ok().eTag(…)` from the version.
- **Streaming**: `StreamingResponseBody`, `SseEmitter`, or `Flux<T>` as `application/x-ndjson`; the async request timeout ends them (`spring.mvc.async.request-timeout`).
- **Paging**: `Window<T>` with `ScrollPosition.keyset()`, or `Slice<T>`: `Page<T>` counts every time. Lower `spring.data.web.pageable.max-page-size` from 2000, allow-list the sort, end it in the id.
- **Slow work**: `@Async` is lost on restart; a durable job needs a table or a broker.
- **Routes and spec**: `/actuator/mappings` when exposed; springdoc serves `/v3/api-docs`.
