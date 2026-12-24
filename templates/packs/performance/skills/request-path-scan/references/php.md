# request-path-scan on PHP (Laravel on FPM or Octane)

FPM: one process per request, so nothing stalls a loop and memory resets. Octane: long-lived workers, where statics and singletons survive the request (`memory-growth-scan` §4).

| § | Search for | Good shape |
|---|---|---|
| 3 | `Http::get(` in a loop | `Http::pool` over a bounded set, a batch endpoint |
| 12 | `Http::` or Guzzle with no `timeout` | `->timeout(…)->connectTimeout(…)` |
| 16, 17 | `SESSION_DRIVER=file`, `CACHE_STORE=array` or `file` | redis or database |
| 19 | `FILESYSTEM_DISK=local`, `Storage::disk('local')` | object storage |
| 20 | `Schedule::` with no `onOneServer()`; `migrate --isolated` skips and exits 0 while another holds the lock | `onOneServer()`, a release step |
| 22 | `QUEUE_CONNECTION=sync` | a real queue |
| 23, 24 | `ShouldQueue` with no `ShouldBeUnique` or dedupe, `retryUntil` | Horizon, an idempotency key |
