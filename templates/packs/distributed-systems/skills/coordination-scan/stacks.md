# coordination-scan: what other stacks do by default

Read the part for the stack you found, then run `scripts/coordination-stacks.sh`. Each hit is a candidate. Facts carry their row in
[`broker-semantics.md`](../../../../snippets/broker-semantics.md) (`LO`, `SD`, `TM`).

| Stack | What to know | § |
|---|---|---|
| redis-py `lock()` | no `timeout` means no expiry; `extend()` raises without one; `acquire(blocking=False)` returns a boolean to check | 2, 3, 4 |
| Celery beat, RedBeat, APScheduler | two beats fire twice unless one lock guards them; the zone is `timezone` with `enable_utc` | 11 |
| Redisson | the watchdog renews every lock taken without a lease time; passing `leaseTime` turns it off; `tryLock` returns a boolean | 3, 4 |
| Spring Data Redis, Jedis | `setIfAbsent(k, v)` has no expiry; `delete(k)` removes anybody's lock | 1, 2 |
| ShedLock | a run past `lockAtMostFor` can overlap; hosts' clocks must agree, or use `usingDbTime()` | 4, 8 |
| Quartz, clustered | needs a JDBC store and clocks within a second | 8 |
| go-redsync | expiry 8 s; `Unlock()` and `Extend()` return a result: `defer m.Unlock()` hides "it expired while you worked" | 3, 4 |
| go-redis | `SetNX(..., 0)` sets no expiry | 2 |
| client-go leader election | it does not fence; the work must stop when its context ends; lease > renew deadline > 1.2 x retry period | 6 |
| etcd mutex | the key's revision is a fencing number | 4 |
| Go `time` | `time.Since` is monotonic until the value is rounded, moved to another zone or read back from storage | 7, 8 |
| DistributedLock (.NET) | `TryAcquire` returns null when not taken; `HandleLostToken` tells you it was lost | 3, 4 |
| Laravel, Rails | `onOneServer`, `withoutOverlapping(minutes)`, `Cache::lock(name, seconds)`: read by hand, no search here | 4, 11 |

Monotonic clocks: Python `time.monotonic()`, Java `System.nanoTime()`, .NET `Stopwatch`, Go `time.Since(start)`.
Quiet by design: a TTL or a null check on the next line, `threading.Lock`, `sync.Mutex`, a time difference that is only logged.
