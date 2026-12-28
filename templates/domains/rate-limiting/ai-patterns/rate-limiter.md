---
name: rate-limiter
description: "Pattern: Rate limiting / quotas / throttling (shared-store, atomic, per-identity)"
kind: ai-pattern
---

# Pattern: Rate limiting / quotas / throttling (shared-store, atomic, per-identity)

For public APIs, sign-in and code endpoints, plans with different limits, and anything costly. Not for metered billing (exact records), nor for protecting one slow dependency (a circuit breaker).

| Method | Behaviour | Use |
|---|---|---|
| Token bucket | a burst, then a steady rate | default |
| Sliding window counter | near exact, two counters | "N per hour" promises |
| Fixed window | up to twice the limit at the edge | rough caps, daily quotas |
| Concurrency cap | how many run at once | exports, model calls |

Prefer your framework's or gateway's maintained limiter with a shared store. Check its default store: many count in memory. Writing your own, on Redis:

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

- **Key**: policy name (the route's *template*, so `/orders/1` and `/orders/2` share one) and tenant, else address. A route with no policy gets the default one, never none.
- `cost` above `capacity` can never pass: refuse it when the app starts.
- Give the store call a short timeout; a slow limiter must not become the outage. On error, count it, alert, then the route's written choice: pass, or a small per-process limit.
- **Address**: start at the socket's peer; while it is one of your proxies, take the next `X-Forwarded-For` entry **from the right**. Your framework's trusted-proxy setting does the same; "trust everything" is the fault. Count IPv6 by /64, since one user owns the whole range.
- `Retry-After` is the standard header. `RateLimit-*` names come from an IETF draft that has since moved to `RateLimit` and `RateLimit-Policy`: pick one form and document it. Send them on successes too.
- **Sign-in** takes three limits: per address; per account and address (tight); per account from everywhere (looser, leads to a challenge or delay, not a lock). The same answer whether the account exists or not.
- **Concurrency**: a slot in a sorted set scored by expiry, released in `finally`; expired slots drop, so a killed worker does not keep one for ever.
- Limits per plan live in the plan's data. Be generous per address: offices and mobile networks share one. Try a new limit in log-only mode first. A rough limit at the CDN takes the floods.

Prove: `/probe-limits` in parallel on two instances, exactly the limit passes; store stopped, sign-in is still limited, reads work, an alert fires; tenant A used up, tenant B unaffected.
