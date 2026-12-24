# Proof oracles: infrastructure, the edge proxy

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **T** is a tool on files, **P** the offline plan JSON, **K** a scratch kind cluster, **H** the edge harness, **L** live and read-only, **S** a static trace with both ends, defaults included.

- Copies under `$SCAN`, offline plans and scratch clusters only. No `apply`, `destroy`, `import`, `state mv/rm`, install or patch anywhere else, ever.
- Every `kubectl`, `helm` and `kind` call carries `KUBECONFIG="$SCAN/kind.kubeconfig"`; an unset one is refused, and `~/.kube/config` is never read.
- Terraform: `init -backend=false` on a copy, fake credentials, `plan -refresh=false`, `mock_provider`. Never run `gixy --fix`, `helm dependency update` or `checkov --download-external-modules` in the project tree.
- Read the versions first (Terraform, Kubernetes minor, Helm major, controller tag). Version not read: Unconfirmed, with the probe written out.
- Count objects, not exit codes: a tool that read fewer objects than were rendered is NOT-RUN for the rest. A live target the user did not confirm is `NO-DATA(<target>)`.

Settled questions: [`../precedents/infrastructure.md`](../precedents/infrastructure.md).

## Edge harness (`edge-harness.py`)

`edge-reliability-scan/scripts/edge-harness.py` (stdlib, `python3 -I`) is an upstream that counts
hits per method and path, can stall, close mid-body, return 502/503/504 or stream SSE, and probes an
idle gap. It runs behind the project's **own** proxy image or config (a stock `caddy` cannot load an
`xcaddy` build, precedents § 49), never in front of a real service. `curl -w '%{http_code}
%{time_total}\n'` drives the timing variants; `curl --http3-only` the protocol variant.

## Class variants

### V282. Timeout chain (IV-7): hop table + curl (`edge-reliability-scan` §1, §8; `serverless-reliability-scan` §1)

- every hop of each public route: CDN (CloudFront `origin_read_timeout`, Cloudflare proxied [K?]), LB idle (ALB 60 s, GCP backend service 30 s, DO LB annotations), API Gateway (REST regional / private / edge, HTTP API; precedents § 24), ingress (annotations, Gateway `HTTPRoute.timeouts`), proxy (nginx `proxy_read_timeout`, Caddy `response_header_timeout`, Traefik `serversTransport`, HAProxy `timeout server`: unset is infinite, Envoy route 15 s), sidecar, app server (Node `requestTimeout`, Fastify, gunicorn `--timeout`, uvicorn, Go `http.Server`, Puma), **the app's own HTTP client**, DB `statement_timeout`; Lambda ↔ API Gateway integration (SLS-01)
- E12 upload and body: `client_max_body_size`, `proxy-body-size`, Traefik `readTimeout` against the slowest legitimate upload (`0` = unlimited is security's)
- HTTP/1.1 and HTTP/2; a cold start after deploy; the slowest legitimate route class (exports, reports, uploads, webhooks; SSE and WS exempt → V286)
- pass: the hop table holds `each request timeout ≥ the slowest legitimate request behind it` with every value cited; `curl -w '%{http_code} %{time_total}'` through the chain completes the slowest route, and a 5 MB slow upload completes

### V283. Keep-alive (+ hop headers and access logs): idle-gap probe (`edge-reliability-scan` §2, §7, §11, §15)

- E2 idle inversion: each hop's idle timeout must exceed the idle timeout of the hop in front of it (ALB 60 s → Node `keepAliveTimeout` 5 s is the canonical 502; GCP needs > 600 s); E10 upstream keepalive unused (version-gated, precedents § 33)
- E11 forwarding headers, redirect-loop half (`X-Forwarded-Proto` not trusted behind TLS termination → an http → https loop; client-IP trust is security 7e); E15 compression (`gzip_types`, `gzip_proxied`; the CDN compresses or not)
- E6 access-log volume (health and static not excluded); E21 format: a request id minted (`$request_id`, `{http.request.uuid}`, ingress-nginx `generate-request-id` [K?]) and forwarded (`X-Request-Id`), upstream timing fields present; log **content** is security `data-exposure-scan` §6
- pass: an idle-gap probe at LB-idle − 1 s and + 1 s gives no 502; an http request redirects once; one request through every hop carries one id in every hop's log line with upstream timing

### V284. Non-idempotent retries (E3): hit counter (`edge-reliability-scan` §3, §9, §10)

- POST, PUT, PATCH, DELETE × connect-refused (safe), timeout-after-send, 502/503/504 from upstream, reset mid-body × every layer: nginx `proxy_next_upstream` with `non_idempotent` (default is precedents § 35), Caddy `lb_retry_match` with a write method (precedents § 48), Envoy `retry_policy` with no method gate, Traefik `retryNonIdempotentMethod: true`, HAProxy `retry-on`, mesh retries, client SDK retries, queue redelivery; with and without an idempotency key the app enforces **and** the client sends
- E13 rate-limit shape, ops half: `limit_req` without `burst`; `$binary_remote_addr` behind a CDN; 503 vs 429; E14 health checks: passive only, a deep check that ejects the whole pool, HAProxy `server` without `check`
- pass: `edge-harness.py` counts exactly N executions for N POSTs through a failing upstream; 10 parallel requests get 429, not 503; killing one upstream sheds only its share

### V285. Re-resolution (E7): upstream IP change (`edge-reliability-scan` §5)

- a variable `proxy_pass` with no `resolver`; a literal ELB, RDS or SaaS hostname in an `upstream` block resolved once at start; `resolve` on upstream servers; IPv6 answers (`ipv6=off`); resolver timeout; TTL-0 records; a headless or ExternalName Service (ClusterIP is precedents § 32)
- pass: the harness changes the upstream's address and the proxy follows within the record's TTL, with no 502 window beyond it

### V286. Streaming (E8/E9) and drain (E16): SSE spacing + reload (`edge-reliability-scan` §6, §12)

- SSE, long-poll, chunked download, gRPC-web, WebSocket, HTTP/2 streams; idle longer than every read timeout; buffering (version-gated: precedents § 30); `Upgrade` / `Connection` headers forwarded
- E16 drain on reload or rollout: nginx `worker_shutdown_timeout`, Traefik `graceTimeOut`, HAProxy `hard-stop-after`, Caddy `grace_period` / `stream_close_delay`; a reload during an open stream
- pass: SSE events arrive at the upstream's spacing, not batched; an `Upgrade` request gets 101; a reload or rolling restart under load closes no open stream before its drain window

### V287. Silent rejection (E17) and protocol support (E18–E20): the deploy step fails (`edge-reliability-scan` §13, §14)

- a static typo, a dynamic typo (Traefik drops the whole file and keeps running), an unknown middleware reference, a route to a missing service, a missing cert file: each must **fail the deploy step**, not log (precedents § 40)
- validation lanes: `nginx -t -p $SCAN`, `caddy adapt` / `caddy validate` **with the project's own image when plugins exist**, else NOT-RUN (precedents § 49); Traefik booted against an empty provider then grep `ERR`; `haproxy -c`; `envoy --mode validate`
- E18 HTTP/3 advertised (Caddy `protocols` unset) behind a TCP-only LB; E19 on-demand TLS `ask` endpoint returning 200 for an unknown domain (Caddy 2.8+ fails closed with no `ask`); E20 ingress-nginx still deployed (one finding per site with K-INGRESS-RETIRED)
- pass: each seeded typo makes the deploy step exit non-zero; `curl --http3-only` either succeeds or h3 is not advertised; the `ask` probe refuses an unknown domain
