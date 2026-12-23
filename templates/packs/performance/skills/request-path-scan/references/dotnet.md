# request-path-scan on .NET (ASP.NET Core)

Thread pool with async. A sync wait holds a pool thread, and the pool grows slowly.

| § | Search for | Good shape |
|---|---|---|
| 1 | awaits in series that share nothing | `Task.WhenAll` |
| 2 | `Task.WhenAll(x.Select(` | `Parallel.ForEachAsync` with `MaxDegreeOfParallelism`, `SemaphoreSlim` |
| 4 | `.Result`, `.Wait()`, `GetAwaiter().GetResult()`, `Thread.Sleep(`, sync `.ToList()` in an async handler | `await` all the way |
| 7 | `new HttpClient(` per call: critical, it runs out of sockets | `IHttpClientFactory` |
| 8 | `new JsonSerializerOptions` per call. Static `Regex` methods cache | a static |
| 12 | `InfiniteTimeSpan` | `Timeout`, a linked `CancellationToken` |
| 13 | `MaxRequestBodySize`, Kestrel limits | set per route |
| 14 | `Channel.CreateUnbounded` | a bounded channel, the concurrency limiter |
| 16 | `AddDataProtection()` with no `PersistKeysTo…`, `AddDistributedMemoryCache(` | a persisted key ring, a real distributed cache |
| 17, 18 | `AddMemoryCache(` as the truth, `AddRateLimiter(` (per instance) | a shared store or gateway |
| 20 | `BackgroundService`, `RecurringJob.AddOrUpdate` with `UseInMemoryStorage(`, `Database.Migrate()` | Hangfire or Quartz clustered, a release step |
| 21 | `AddSignalR(` alone | the Redis backplane |
| 22 | `Task.Run(` in a handler, `async void` | a queue or outbox |

Proof: `dotnet-counters`, a pool queue above 0 while threads climb; BenchmarkDotNet `[MemoryDiagnoser]` for §8.
