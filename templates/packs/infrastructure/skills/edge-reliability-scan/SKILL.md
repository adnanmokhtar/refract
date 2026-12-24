---
name: edge-reliability-scan
description: "Use when asked about 502s, 504s, dropped WebSockets, a POST that ran twice, uploads cut off or streams that arrive all at once, or to check nginx, Caddy, Traefik, HAProxy, Envoy, an ingress, load balancer or CDN before release. Reads every hop on each route."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: edge-reliability-scan

The faults live **between** hops: a proxy that gives up at 30 s before a 60 s export; an app that closes idle sockets at 5 s behind a balancer that keeps them 60 s; a proxy that sends a timed-out POST again. `nginx -t` passes all of them.

A candidate is a finding when the config is **deployed**, the event happens (a request slower than the shortest hop, an idle gap, an address that changes, a reload), the **version** makes it true, and neither another hop nor the app absorbs it.

## Run it

`bash scripts/edge-reliability-scan.sh <root>` from this skill's folder (`NGINX_VERSION=<tag>`; `SCAN=<k8s-render-scan's folder>` adds configs held in YAML). The rows give each nginx location its effective values. The number that opens a group is the class.

Without Bash: read every proxy file, ingress annotation, balancer and CDN resource, and the app server's start file. **Write one line per route: each hop, its request timeout, idle timeout, body limit, buffering and retry, with the file or the vendor default. Ask every class of every location, including those that inherit.**

Defaults: nginx read 60 s, body 1 MB; ALB idle 60 s; GCP backend 30 s, keep-alive 600 s; CloudFront origin 30 s; Envoy route 15 s; HAProxy and Caddy none; Traefik read 60 s; Node keep-alive 5 s, gunicorn 2 s, uvicorn 5 s.

## Classes

### 1. Timeouts
A hop shorter than the slowest honest request behind it (export, report, upload, import, webhook), and the route does not answer 202 and let the client poll. The user sees 504 while the work still runs. High.

### 2. Keep-alive
An idle timeout **shorter** than the hop in front that reuses the connection: random 502s when quiet. Node behind ALB: 65 s, `headersTimeout` above it; behind GCP above 600 s. Low: an nginx `keepalive` pool with no `proxy_http_version 1.1` and `Connection ""` before 1.29.7 (from 1.29.7 it is the default). High.

### 3. A write sent twice
`proxy_next_upstream … non_idempotent`; Caddy `lb_retry_match` with POST; `retryNonIdempotentMethod: true`; HAProxy `retry-on all-retryable-errors`; Envoy retry on 5xx with no method limit; and the handler enforces no idempotency key. Safe: nginx's default; Caddy `lb_try_duration` alone; retry on connect failure only. High.

### 4. One user's page from the cache (fallback)
`proxy_cache` on a signed-in route with no bypass on the cookie or `Authorization`. Security `iac-scan` §6 owns it: with that pack do not run it here. Without it, list as `security-class (owner pack not installed)`, ungraded.

### 5. A name resolved once
`proxy_pass` to a variable with no `resolver` at any level (502 at runtime); a cloud host name in `upstream` with no `resolve` (stale after its address changes). Safe: a ClusterIP Service name. High.

### 6. Streams
Server-sent events behind `proxy_buffering on` with no `X-Accel-Buffering: no` from the app; a WebSocket location with no `Upgrade` and `Connection`; a read timeout under the app's heartbeat. Safe: Caddy and ingress-nginx for events. High.

### 7. Redirect loop
TLS ends at one hop, the next sees http and redirects to https for ever. Medium.

### 8. Body limits
An edge limit under what the app accepts (no `client_max_body_size` is 1 MB); a read timeout that cuts a slow upload. High.

### 9. Rate limits
No `burst`; status 503 where 429 is meant; the key is the proxy's address, so all users share one bucket. Medium.

### 10. Health checks
`max_fails=0` or no `check` with more than one server; a check that calls the database, so one blip removes every server. Medium.

### 11. Compression
Large JSON sent plain: `gzip on` with no `gzip_types`; `gzip_proxied off` behind a CDN. Low.

### 12. Reload
WebSockets with no `worker_shutdown_timeout`; a Caddy reload that closes every stream (`stream_close_delay`); Traefik's 10 s grace with longer requests; a drain longer than the pod's grace. High.

### 13. A broken config that deploys
The deploy step validates nothing (`nginx -t`, `caddy validate`, `haproxy -c`); Traefik's file provider or Caddy `--watch` rejects a file and keeps running: 404 on each of its routes. High.

### 14. Protocol and support
HTTP/3 offered with no UDP path (low); an on-demand TLS `ask` that says yes to any name (medium); ingress-nginx, retired since 2026-03, on the request path (high; one finding with `k8s-api-version-scan` §4).

### 15. Access log
No request id, or the app logs another one; no upstream time; health checks fill it. Low. What the log contains is security's.

## Prove it

Shapes: [`edge.md`](../../../../snippets/proof-oracles/edge.md) V282 to V287. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 30 to § 41, § 48, § 49, § 62.

- In files: the value **and** the longer request, the hop in front, or the default it overrides. Read the handler for the idempotency key and the slow work.
- `scripts/edge-harness.py` on 127.0.0.1, behind the project's own proxy image: `serve --port=P --mode=<ok | slow:S | bad | reset | sse:N:GAP>`, then `hits` (§3), `idle` (§2), `sse` (§6). Stop what it started.
- A Caddy build with plugins needs the project's image; stock `caddy adapt` is NOT-RUN. An absolute `include` is not read until you map it to the repo's copy.
- A vendor default needs a dated page, else Unconfirmed. Never probe a deployed host the user did not confirm.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: a config edit that never reaches the proxy `k8s-wiring-scan` §1; pod shutdown `k8s-availability-scan` §7, app drain devops `deploy-safety-scan`; Lambda behind API Gateway `serverless-reliability-scan` §1; client address trust security `iac-scan` §6.

## Output

```
/api/export: CDN 30 s (cdn.tf:12) > ALB idle 60 s (default) > nginx read 30 s (nginx.conf:40) > app 120 s (main.ts:9)   shortest: CDN
<file:line>  high  §3 retry  <route, what is sent again, what the user pays>. Fix: <change>. Proof: <trace | harness counts | unconfirmed: step>
§1 1 found · §2 none · … · not run: <why>
```

All fifteen classes get a state on every run.
