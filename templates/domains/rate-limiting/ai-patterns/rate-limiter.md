---
name: rate-limiter
description: "Pattern: Rate limiting / quotas / throttling (shared-store, atomic, per-identity)"
kind: ai-pattern
---

# Pattern: Rate limiting / quotas / throttling (shared-store, atomic, per-identity)

**Use it** on public APIs, sign-in and code endpoints, plans with different limits, and anything costly.

**Not** for metered billing (exact records), for protecting one slow dependency (a concurrency limit, a circuit breaker), or for a process with no outside callers.

## Pick one

| Method | Behaviour | Use |
|---|---|---|
| Token bucket | a burst, then a steady rate | default |
| Sliding window counter | near exact, two counters | "N per hour" promises |
| Fixed window | up to twice the limit at the edge | rough caps, daily quotas |
| Concurrency cap | how many run at once | exports, model calls |

Prefer your framework's or gateway's maintained limiter when it has a shared store. Check its default store: many count in memory.

## Example: token bucket in Redis

```lua
-- KEYS[1] bucket. ARGV: capacity, refill per second, cost
local cap, rate, cost = tonumber(ARGV[1]), tonumber(ARGV[2]), tonumber(ARGV[3])
local t = redis.call('TIME')                       -- the store's clock; app clocks differ
local now = tonumber(t[1]) + tonumber(t[2]) / 1e6
local b = redis.call('HMGET', KEYS[1], 'n', 'at')
local n, at = tonumber(b[1]) or cap, tonumber(b[2]) or now
n = math.min(cap, n + math.max(0, now - at) * rate)
local ok = n >= cost
if ok then n = n - cost end
redis.call('HSET', KEYS[1], 'n', n, 'at', now)
redis.call('EXPIRE', KEYS[1], math.ceil(cap / rate) + 1)  -- gone once it would be full
return { ok and 1 or 0, math.floor(n), ok and 0 or math.ceil((cost - n) / rate) }
```

```ts
async function limit(req: Request, res: Response, next: Next) {
  const p = policyFor(req.route.template);               // no policy: the default, never "none"
  const who = req.auth ? `t:${req.auth.tenantId}` : `ip:${clientAddress(req)}`;
  let r: Verdict;
  try {
    r = await limiter.take(`rl:${p.name}:${who}`, p.capacityFor(req.auth?.plan), p.rate, p.cost);
  } catch (e) {
    metrics.inc('ratelimit_store_error', { policy: p.name });
    if (p.onOutage === 'allow') return next();
    r = localStrict.take(`${p.name}:${who}`);            // small, per process, only while the store is down
  }
  res.setHeader('RateLimit-Limit', p.capacityFor(req.auth?.plan));
  res.setHeader('RateLimit-Remaining', r.remaining);
  if (r.allowed) return next();
  res.setHeader('Retry-After', Math.max(1, r.retryAfter));
  return sendError(res, 429, 'rate_limited');
}
```

- `cost` above `capacity` can never pass: refuse it when the app starts.
- Give the store call a short timeout; a slow limiter must not become the outage.
- `RateLimit-*` names come from an IETF draft that has since moved to `RateLimit` and `RateLimit-Policy`. Pick one form and document it. `Retry-After` is the standard one.

## Client address

```ts
function clientAddress(req: Request): string {
  let ip = req.socket.remoteAddress!;
  const hops = String(req.headers['x-forwarded-for'] ?? '').split(',').map((s) => s.trim()).filter(isIp);
  while (trustedProxies.contains(ip) && hops.length) ip = hops.pop()!;  // from the right
  return isIPv6(ip) ? prefix64(ip) : ip;
}
```

Your framework's trusted-proxy setting does the same. "Trust everything" is the fault.

## Sign-in

Three limits together: per address; per account and address (tight); per account from everywhere (looser, leads to a challenge or delay, not a lock). Count before the password hash runs. Answer the same whether the account exists or not.

## Concurrency

Take a slot in a sorted set scored by expiry, release in `finally`, and let expired slots drop, so a killed worker does not keep one for ever.

## Prove it

- `/probe-limits` in parallel, on two instances: exactly the limit passes.
- A new `X-Forwarded-For` on each call changes nothing.
- Stop the store: sign-in is still limited, reads still work, an alert fires.
- Tenant A used up: tenant B unaffected.
