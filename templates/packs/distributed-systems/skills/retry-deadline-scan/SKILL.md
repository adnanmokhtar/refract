---
name: retry-deadline-scan
description: "Use when asked to check retries, timeouts and backoff, or why a call was charged twice, hammered a slow service or outlived its caller: what is retried, caps, waits, stacked layers, unsafe writes, deadlines."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: retry-deadline-scan

A retry is safe when the error can pass, the tries end, the waits grow, one layer does it, and doing it twice does no harm. A deadline
is real when it reaches the last call and stops it. Read-only.

## Run it

`bash <this skill's folder>/scripts/retry-deadline-scan.sh [root ...]` from the repository root. `0a` to `0c` are the inventory; read the
named policies in `0b` before anything else, many calls share one. The nesting lines come from
`messaging-scan/scripts/ds-inventory.py`. A `NOT-RUN` line means that class was not looked at.

Without Bash, or on about 40 files or fewer: read every client wrapper, retry helper, job option and consumer whole.

## Fill one row per outside call

From the job or request down to the client: each layer's file and line, its attempts, its waits, its timeout, and whether a failure
that used all its tries goes up to the next layer. Then: **total calls** = attempts multiplied across layers, and **worst time** = attempts times timeout plus the waits.
Library defaults count as layers: AWS SDK, Stripe, gRPC, axios-retry, Polly, Resilience4j, BullMQ (search the library in
[`broker-semantics.md`](../../../../snippets/broker-semantics.md)).

Not a retry: polling for a status, reconnecting a socket, a periodic job. A hit is a finding when a deployed process runs it and nothing
else controls it: a filter in the shared client, a key made by the caller, a service mesh rule in the repository.

## The classes

**§1 A permanent error is retried** (medium; high with no cap). A 4xx, a validation error, a declined card or a programming error goes round again:
no condition, a condition that is always true, `catch (Exception)`. Retry only 408, 429, 5xx, network errors and timeouts. The other way round also counts:
a passing error (429, 503) treated as final.

**§2 No end** (high). Unlimited attempts, `while (true)` around a call, a cap read from config with no default, a job re-added by its own catch.

**§3 Waits that hurt** (medium). No wait, a fixed wait or no jitter across many clients, `Retry-After` ignored, a wait longer than the lock or the
request. A named backoff that is not registered waits zero.

**§4 Layers multiply** (high above the bound). Three tries in the client, three in the service and five in the queue are 45 calls to a
service that is already down. One layer retries, and at most `THR-RES-RETRY` attempts in total; the others pass the failure up. A retry inside a
breaker or outside it changes what the breaker counts.

**§5 A write that is not safe twice is retried** (high; BLOCKER for money, stock and customer messages). A POST, a charge, a send or an insert with no idempotency
key, or a key made inside the attempt, so each try is new. The key must be made once, stored with the operation and reused after a crash. Know the
defaults: axios-retry skips POST on a 5xx and retries it on a network error, go-retryablehttp and the .NET standard handler retry POST. A
timeout is an unknown result, not a failure: look the result up before trying again.

**§6 The second try starts from a dirty state** (high). The entity manager keeps the failed changes, a stream is already read, an array is
pushed twice, a counter is raised twice, or an earlier finished step runs again because the whole function is retried.

**§7 The deadline does not travel** (medium; high when a write lands after the caller gave up). No timeout at all; an `AbortSignal` or context not passed on;
`Promise.race` with a timer, which reports a failure while the work goes on; a gRPC server that never reads the caller's deadline; a queued one-time code or quote with no
expiry, delivered an hour late.

**§8 The inner limit is longer than the outer** (high). A client timeout times its attempts plus waits longer than the request, the job
lock, the visibility timeout or the gateway above it: the caller gives up and starts a second run while the first goes on.

## Not graded here

A call with no timeout on a request path: performance `request-path-scan`. The consumer's ack and dead letters: `messaging-scan`. A workflow engine's own
retry options: `workflow-scan` §3. Money races: security `logic-race-scan`. List them as routed.

## Prove it

A local stub server that counts calls and can answer 400, 429 with `Retry-After`, 503, or accept and then hang; fake timers for waits.
§1: a 400 gives one call. §2, §4: a server that is down gives at most the bound. §5: accept then drop the reply: one effect, one key. §6: fail once
after the first step: each step happened once. §7: abort the caller and the stub sees the abort. §8: the sums above, with both lines cited, are proof.
Recipes: search `V304` to `V309` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). With neither, *unconfirmed* with the test named. Known false
alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

A fix never turns retries off for errors that pass, and never adds a second layer.

## Output

One line per finding, the layer table for every §4 and §8 row, then one line per class, all eight:

```
src/pay/client.ts:22 [report-with-fix] BLOCKER §5: POST /charges is retried 3 times and the key is made at :24 inside the attempt; a lost reply charges twice.
  Fix: take the key from the payment row (src/pay/pay.ts:18). Proof: V307, fails today.
Layers: jobs/pay.ts:9 (5) x pay/client.ts:22 (3) = 15 calls; worst 5 x 95 s against a 30 s lock
Class coverage: §1 checked (5 hits, 1 finding) · §7 checked (2, 0) · §3 not run (<why>)
```

`[report-with-fix]`: the call, the policy and the effect are shown. `[report-flagged]`: one link is unproven, and the line names it. A high finding is
confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
