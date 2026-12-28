---
name: retry-deadline-scan
description: "Finds retries and timeouts that do harm: a call charged twice, a slow service hammered, work that outlives its caller, stacked retry layers, missing caps or jitter. Not a path with no timeout (request-path-scan) or dead letters (messaging-scan)."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# retry-deadline-scan

A retry is safe when the error can pass, the tries end, the waits grow, one layer does it, and doing it twice does no harm. A deadline is real when it reaches the last call and stops it. Read-only.

A finding needs a **deployed** process and no other control: a filter in the shared client, a key made by the caller, a service mesh rule in the repository. Polling for a status, reconnecting a socket and a periodic job are not retries.

## Run it

`bash <this skill's folder>/scripts/retry-deadline-scan.sh [root ...]` from the repository root. `0a` to `0c` are the inventory; read the named policies in `0b` before anything else, many calls share one. The nesting lines come from `messaging-scan/scripts/ds-inventory.py`. `NOT-RUN`: not looked at.

Without Bash, or on about 40 files or fewer: read every client wrapper, retry helper, job option and consumer whole.

**Fill one row per outside call**, from the job or request down to the client: each layer's file and line, its attempts, its waits, its timeout, and whether a failure that used all its tries goes up to the next layer. Then **total calls** = attempts multiplied across layers, and **worst time** = attempts times timeout plus the waits. Library defaults count as layers: AWS SDK, Stripe, gRPC, axios-retry, Polly, Resilience4j, BullMQ (search the library in [`broker-semantics.md`](../../../../snippets/broker-semantics.md)).

## Classes

- **§1 A permanent error is retried** (medium; high with no cap): no condition, one that is always true, `catch (Exception)`. Retry only 408, 429, 5xx, network errors and timeouts. The other way round also counts: a passing error (429, 503) treated as final.
- **§2 No end** (high): unlimited attempts, `while (true)` around a call, a cap read from config with no default, a job re-added by its own catch.
- **§3 Waits that hurt** (medium): none, fixed, or no jitter across many clients; `Retry-After` ignored; a wait longer than the lock or the request. A named backoff that is not registered waits zero.
- **§4 Layers multiply** (high above the bound): three tries in the client, three in the service and five in the queue are 45 calls to a service that is already down. One layer retries, at most `THR-RES-RETRY` attempts in total; the others pass the failure up. A retry inside a breaker or outside it changes what the breaker counts.
- **§5 A write that is not safe twice is retried** (high; BLOCKER for money, stock and customer messages): a POST, charge, send or insert with no idempotency key, or a key made inside the attempt. The key is made once, stored with the operation and reused after a crash. axios-retry skips POST on a 5xx and retries it on a network error; go-retryablehttp and the .NET standard handler retry POST. A timeout is an unknown result, not a failure: look the result up before trying again.
- **§6 The second try starts from a dirty state** (high): the entity manager keeps the failed changes, a stream is already read, an array is pushed twice, a counter raised twice, or an earlier finished step runs again because the whole function is retried.
- **§7 The deadline does not travel** (medium; high when a write lands after the caller gave up): no timeout at all; an `AbortSignal` or context not passed on; `Promise.race` with a timer, which reports a failure while the work goes on; a gRPC server that never reads the caller's deadline; a queued one-time code or quote with no expiry.
- **§8 The inner limit is longer than the outer** (high): a client timeout times its attempts plus waits longer than the request, the job lock, the visibility timeout or the gateway above it: the caller starts a second run while the first goes on.

**Routed:** a call with no timeout on a request path performance `request-path-scan`; the consumer's ack and dead letters `messaging-scan`; a workflow engine's own retry options `workflow-scan` §3; money races security `logic-race-scan`.

## Proof

A recipe per class: search `V304` to `V309` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). A local stub server that counts calls and can answer 400, 429 with `Retry-After`, 503, or **accept, do the work and drop the reply** (§5); fake timers for waits. For §8 the sums, with both lines cited, are proof. Otherwise *unconfirmed* with the test named. Known false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

A fix never turns retries off for errors that pass, and never adds a second layer.

## Output

One line per finding, the layer table for every §4 and §8 row, then one line per class, all eight:

```
src/pay/client.ts:22 [report-with-fix] BLOCKER §5: POST /charges is retried 3 times and the key is made at :24 inside the attempt; a lost reply charges twice.
  Fix: take the key from the payment row (src/pay/pay.ts:18). Proof: V307, fails today.
Layers: jobs/pay.ts:9 (5) x pay/client.ts:22 (3) = 15 calls; worst 5 x 95 s against a 30 s lock
Class coverage: §1 checked (5 hits, 1 finding) · §7 checked (2, 0) · §3 not run (<why>)
```

`[report-flagged]` instead, when one link is unproven: name it. A high finding is confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, a second pass and `self-verified`.
