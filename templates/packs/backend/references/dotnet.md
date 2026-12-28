# ASP.NET Core

What model binding, `Ok(null)` and `HttpClient` do by default: `references/jvm-dotnet.md` of each detector. .NET 10 is the LTS release; 8 and 9 left support in November 2026.

- **`[ApiController]`** gives the automatic 400 with `ProblemDetails`. Minimal APIs validate nothing before .NET 10, and there only after `AddValidation()`.
- **Lifetimes**: a singleton that takes a scoped service (a `DbContext`) keeps it for ever; in a `BackgroundService`, `CreateScope()` for each run. `IOptions<T>` never reloads. `ValidateOnStart()` makes a bad setting stop the boot.
- **`DbContext`** is not thread-safe: `Task.WhenAll` over one context throws. `AsNoTracking()` on reads; project with `Select`. `ExecuteUpdateAsync` and `ExecuteDeleteAsync` skip the change tracker, interceptors on save, and the concurrency token. A global query filter is switched off whole by `IgnoreQueryFilters()`: soft delete and tenant together, unless named filters (EF Core 10) are used.
- **Migrations** run as a deploy step (a bundle or script), not `Migrate()` at start with several replicas.
- `.Result` and `.Wait()` use up the thread pool under load. Pass the endpoint's `CancellationToken` down.
- `HttpClient` from `IHttpClientFactory`; one built per call uses up sockets, a static one keeps old DNS. Its default timeout is 100 s.
- **Errors**: `AddProblemDetails()`, `UseExceptionHandler()` and an `IExceptionHandler` for the domain's errors.
- **Limits**: `AddRateLimiter` answers **503** unless `RejectionStatusCode = 429`, sends no `Retry-After` unless `OnRejected` does, and counts in one process. Partition by tenant or user (`RateLimitPartition`), or one caller takes it all.
- **Conditional**: a `[Timestamp]` or concurrency token raises `DbUpdateConcurrencyException`: 412 or 409.
- **Streaming**: return `IAsyncEnumerable<T>` from `AsAsyncEnumerable()`; `TypedResults.ServerSentEvents` from .NET 10.
- **Paging**: `Where(x => x.CreatedAt < c.At || (x.CreatedAt == c.At && x.Id < c.Id))` with the same two columns in the order.
- **Slow work**: a `Channel<T>` with a `BackgroundService` is lost on restart; Hangfire or Quartz.NET store it.
- **Routes and spec**: `MapOpenApi()` serves `/openapi/v1.json` (from .NET 9; Swashbuckle before); `EndpointDataSource` lists the endpoints.
