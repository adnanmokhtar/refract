---
description: "Use when asked to test, check or debug WebSockets, live updates, chat, presence or server-sent events: messages missing, seen by the wrong person, or lost on reconnect or with a second instance. Reads the gateway, then runs real clients against a local or staging server."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /test-realtime [--auth] [--fanout] [--burst=1000] [--reconnect] [--negative] [--target=<url>]

Without a flag, all of it. `--target` is local or staging; a burst or a leak test on production is refused.

## 1. Read first

Read whole: gateway or stream handler, access check, publish service and every caller of it, adapter setup, client connection code, proxy settings, number of instances. Put `.claude/lenses/real-time-review.md` to them and report every fault you see: the tests below do not cover every channel.

Search for a send with no room (`io.emit`, `server.emit`, `broadcast.emit`), and for joins with no access check.

## 2. Prepare

Two users in one tenant with different roles, and one user in another tenant, all test accounts, tokens from the environment and never printed. Cause events through the real action (save an order), not a special emit endpoint; such an endpoint in the product is itself a finding. Use the client library the product uses: a plain WebSocket client cannot talk to Socket.IO. Write a script only if the repo has none, beside its other test scripts.

## 3. Run

Security first. **If a foreign join succeeds, or a foreign message arrives, stop and report it.**

| Flag | Step | Expected |
|---|---|---|
| `--auth` | no token, wrong, expired; a message sent before auth finishes | refused; message ignored |
| | cookie auth with a foreign `Origin` | refused |
| | token expires, or user signs out, while connected | disconnected |
| `--negative` | join another tenant's channel; one this role may not see; a wildcard; a malformed message | refused, server still up |
| | tenant B stays connected while A works | B receives nothing |
| | access removed while connected | messages stop |
| (always) | one action | one message, right content, after the data can be read |
| `--burst` | N events | all arrive, or the documented dropping; numbers rise |
| | a client that stops reading | server memory stays level; client dropped or messages merged |
| `--reconnect` | cut the network, cause events, return | each missed event once, or a reload |
| | gone longer than the buffer keeps | told to reload, no silent gap |
| `--fanout` | client on instance A, action on B, by direct ports | arrives |
| | restart one instance | clients return at spread times |

One instance only: start a second on another port. If that is impossible, `--fanout` is INCOMPLETE; through a load balancer you do not know which instance answered.

A message that should **not** come needs a wait: use several times the normal delay, and prove the listener works by sending one that should.

## Report

```
## /test-realtime: <PASS | FAIL | INCOMPLETE>   target=<url>   transport=<…>   instances=<n>
<step>  sent=<n> received=<n> first..last seq=<…>  delay p95=<ms>  → <OK | FAULT | TIMEOUT>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <who sees or misses what>. Fix: <…>
Not run: <step> · <why>
## What to do next
```

Only what you saw. Every fault has its own line, those found by reading too, worst first. A timeout is not a pass.
