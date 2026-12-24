---
description: "Use when asked to test, check or prove a rate limit, quota or throttle, or whether sign-in can be hammered. Reads how each endpoint is limited, then sends a small burst to a local or staging endpoint and reports the real statuses and headers. Refuses production."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /probe-limits <endpoint> [--key <test key>] [--count N] [--reset-wait] [--target <non-production url>]

Proves a limit by what happens, not by what the config says.

## Stop if any of these fails

- The target is `localhost`, `127.0.0.1` or an explicit `--target` known as development or staging. If you cannot tell, stop. A burst on production is an attack on yourself.
- The identity is a test key or test user. For sign-in and codes: a test account, and no real mail or text goes out.
- The endpoint does not charge, send or delete. If it does, use input that is refused after the limiter.

## 1. Read first

Read the limiter, its store, the address resolver, the outage branch and the route list whole, and put `.claude/lenses/rate-limiting-review.md` to them. List public, sign-in and costly routes with **no** limit: a probe of one route never shows those. Write down the policy expected here: who is counted, limit, window or refill, cost.

## 2. Probe

Send `limit + 5` calls (or `--count`) from **one** identity, **in parallel**: calls one after another cannot show a race. Record status, `Retry-After` and the quota headers of each.

```bash
COUNT=25; URL="http://localhost:<port>/<endpoint>"      # COUNT = limit + 5; TEST_KEY comes from the environment
seq "$COUNT" | xargs -P 20 -I{} curl -s -o /dev/null --max-time 10 \
  -w '%{http_code} %header{retry-after} %header{ratelimit-remaining}\n' \
  -H "Authorization: Bearer $TEST_KEY" "$URL"
```

(`%header{}` needs curl 7.84 or later; else dump headers with `-D`.)

| Check | Expected |
|---|---|
| calls that pass | the limit; for a token bucket plus what refilled meanwhile |
| the rest | 429, not 200, 500 or a dropped connection |
| first 429 | `Retry-After` of at least 1, shared error body |
| second identity, straight after | passes |
| a different `X-Forwarded-For` on each call | still refused |
| `/x/1`, `/x/2`, `/x/3` | share one counter |
| two instances, if they can run | same total |
| `--reset-wait`: after `Retry-After` | passes again |
| store stopped (local only) | the written outage choice |

More passed than expected: memory counter, race, wrong caller key, or the store is failing open. Find which, with the line. None passed: the window was already used; wait and repeat.

## Report

```
## /probe-limits: <PASS | FAIL | INCOMPLETE>   <METHOD url>   policy=<who, limit, window, cost>  <path:line>
sent=<n> parallel=<n>   passed=<n>   429=<n>   other=<…>
first 429: Retry-After=<…>  <quota headers as received>
<check>  expected <…>  got <…>  → <OK | FAULT>
Routes with no limit: <METHOD path>  <path:line>  <why it matters>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <what an attacker or a neighbour can do>. Fix: <…>
Not run: <check> · <why>
## What to do next
```

Only numbers you saw. Every fault has its own line, those found by reading too, worst first. PASS needs every check that applies.
