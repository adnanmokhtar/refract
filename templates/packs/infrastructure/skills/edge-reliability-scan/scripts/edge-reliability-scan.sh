#!/usr/bin/env bash
# edge-reliability-scan.sh [root]: timeouts, keep-alive, retries, streaming, limits, health checks, drain and logs at the edge
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/edge.XXXXXX")}"; ES="${ES:-$SK/edge-reliability-scan/scripts}"; ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/.git/**' -g '!**/{test,tests,testdata,__tests__,examples,example}/**' -g '!**/*.{spec,test}.*'
   -g '!*.{md,mdx,lock,snap}' -g '!**/{docs,locales,i18n,translations}/**' -g '!ai/**')
AD='!.{claude,opencode,cursor,windsurf,codex,gemini,kiro,roo,agents}/**'   # installed AI-tool trees: never read by a --hidden grep
E=(-g '*.conf' -g '*.nginx' -g '*.conf.template' -g 'Caddyfile*' -g '*.caddy' -g '*.y*ml' -g '*.toml' -g '*.cfg' -g '*.json' -g '*.tf' -g 'Dockerfile*')

# 0. Which proxies run, at which version, built with which plugins.
echo '# 0 Which proxies run, at which version, built with which plugins.'
rg -n --pcre2 "${E[@]}" "${X[@]}" '\b(nginx(-unprivileged)?|openresty|caddy|traefik|haproxy|envoyproxy/envoy|ingress-nginx/controller)(:|@)[\w.${}-]+|^\s*ARG\s+(NGINX|CADDY|TRAEFIK|HAPROXY|ENVOY)_VERSION=|\bxcaddy\s+build\b|^\s*--with\s+github\.com/' "${ROOTS[@]}"
# nginx: the effective value every location gets, http → server → location (one TSV row per hop and per candidate).
EMB=(); [ -d "$SCAN/embedded/src" ] && EMB=("$SCAN/embedded/src")   # present when k8s-render-scan § 0 wrote $SCAN
python3 -I "$ES/edge-locs.py" ${NGINX_VERSION:+--nginx-version="$NGINX_VERSION"} "${ROOTS[@]}" "${EMB[@]}" > "$SCAN/edge-locs.tsv"
cut -f2 "$SCAN/edge-locs.tsv" | sort | uniq -c; cat "$SCAN/edge-locs.tsv"
# 1. Request timeouts at every hop: proxy, ingress, LB/CDN IaC, Gateway, app server, app client, DB.
echo '# 1 Request timeouts at every hop: proxy, ingress, LB/CDN IaC, Gateway, app server, app client, DB.'
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*(proxy_(read|send|connect)_timeout|(uwsgi|fastcgi|grpc)_read_timeout|send_timeout|client_(body|header)_timeout)\s+\S+|^\s*(response_header_timeout|read_timeout|write_timeout|dial_timeout|try_duration|lb_try_duration)\s+\S+|\b(readTimeout|writeTimeout|responseHeaderTimeout|dialTimeout)\b\s*[:=]|^\s*timeout\s+(client|server|connect|http-request|tunnel|queue)\b|^\s*(timeout|request|backendRequest|stream_idle_timeout|request_timeout):\s*[\x22\x27]?\d|nginx\.ingress\.kubernetes\.io/proxy-(read|send|connect)-timeout|\b(origin_read_timeout|timeout_sec|integration_timeout|timeout_milliseconds)\b\s*=' "${ROOTS[@]}"
rg -n --pcre2 "${X[@]}" -g '!*.{y,ya}ml' -g '!*.json' '\b(keepAliveTimeout|headersTimeout|requestTimeout|connectionTimeout)\s*[=:]|--(keep-alive|timeout-keep-alive|graceful-timeout)\b|^\s*(timeout|keepalive|graceful_timeout)\s*=\s*\d|\b(IdleTimeout|ReadTimeout|ReadHeaderTimeout|WriteTimeout)\s*:|\bpersistent_timeout\b|\bstatement_timeout\b' "${ROOTS[@]}"
# 2. Idle / keep-alive at every hop.
echo '# 2 Idle / keep-alive at every hop.'
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*(keepalive_timeout|keepalive_requests|keepalive)\s+\S+|^\s*(keepalive_idle_conns|idle_timeout)\s+\S+|\b(idleTimeout|idleConnTimeout|maxIdleConnsPerHost)\b\s*[:=]|^\s*timeout\s+http-keep-alive\b|\b(idle_timeout\.timeout_seconds|origin_keepalive_timeout|http_keep_alive_timeout_sec)\b\s*[=:]|(connection-idle-timeout|load-balancer-attributes|http-idle-timeout-seconds|upstream-keepalive-timeout)\b[\x22\x27]?\s*:' "${ROOTS[@]}"
# 3. Retries at the edge, and what lets them replay a request body.
echo '# 3 Retries at the edge, and what lets them replay a request body.'
rg -n -U --pcre2 "${E[@]}" "${X[@]}" '\bproxy_next_upstream\s[^;]*\bnon_idempotent\b|proxy-next-upstream[\x22\x27]?:\s*[\x22\x27]?[^\n]*non_idempotent|retryNonIdempotentMethod:\s*true|^\s*retry-on\s+(?!(none|conn-failure)\s*$)\S|\bretry_on:\s*[^\n]*(5xx|reset|gateway-error|retriable-status-codes)|lb_retry_match\s*\{[^}]*\b(POST|PUT|PATCH|DELETE)\b|^\s*(lb_retries|request_buffers|retries)\s+\S+|^\s*retry:\s*$|\battempts:\s*\d' "${ROOTS[@]}"
# 4. Shared cache (fallback only).
echo '# 4 Shared cache (fallback only).'
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*proxy_cache\s+(?!off\b)\w+|^\s*proxy_ignore_headers\s[^;]*\b(Set-Cookie|Cache-Control|Vary)\b|^\s*(cache|souin)\s*\{?$|\b(cache_policy_id|forwarded_values|query_string_cache_keys)\b|nginx\.ingress\.kubernetes\.io/proxy-cache' "${ROOTS[@]}"
# 5. Names resolved once, resolvers, DNS refresh.
echo '# 5 Names resolved once, resolvers, DNS refresh.'
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*resolver\s+\S|^\s*server\s+[\w.-]+\.[a-z]{2,}(:\d+)?\b(?![^;\n]*\bresolve\b)|^\s*(dynamic\s+(a|srv)|resolvers?)\b|\btype:\s*(STRICT_DNS|LOGICAL_DNS)\b|\bdns_refresh_rate\b' "${ROOTS[@]}"
# 6. What streams (app side), and what the edge does to it.
echo '# 6 What streams (app side), and what the edge does to it.'
rg -n --pcre2 "${X[@]}" -g '!*.{conf,cfg}' 'text/event-stream|\bEventSource\(|X-Accel-Buffering|StreamingResponse|SseEmitter|ServerSentEvent|\bsocket\.io\b|@WebSocketGateway|\bnew WebSocketServer\(|websockets?\.serve|\bws\.Server\b' "${ROOTS[@]}"
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*(proxy_buffering|proxy_request_buffering|flush_interval|stream_close_delay|stream_timeout)\s+\S+|nginx\.ingress\.kubernetes\.io/(proxy-buffering|proxy-request-buffering)|^\s*timeout\s+tunnel\b|\bupgrade_configs\b' "${ROOTS[@]}"
# 7. Forwarding headers and redirect loops.
echo '# 7 Forwarding headers and redirect loops.'
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*proxy_set_header\s+(X-Forwarded-(Proto|For|Host)|Host|X-Real-IP)\b|^\s*header_up\s+[+-]?(X-Forwarded-\w+|Host)\b|\buse-forwarded-headers\b|\b(force-)?ssl-redirect\b|\bforwardedHeaders\b|^\s*option\s+forwardfor\b|\bxff_num_trusted_hops\b' "${ROOTS[@]}"
# 8. Body size at the edge and in the app (the read step compares them).
echo '# 8 Body size at the edge and in the app (the read step compares them).'
rg -n --pcre2 "${X[@]}" '^\s*client_max_body_size\s+\S+|nginx\.ingress\.kubernetes\.io/proxy-body-size|\b(max_size|maxRequestBodyBytes|max_request_bytes)\b|\b(bodyLimit|fileSize|maxFileSize|MAX_CONTENT_LENGTH|DATA_UPLOAD_MAX_MEMORY_SIZE|max_body_size)\b\s*[:=]' "${ROOTS[@]}"
# 9–12. Rate-limit shape · health checks · compression · drain.
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*(limit_req(_zone|_status)?|limit_conn(_zone)?)\s|nginx\.ingress\.kubernetes\.io/limit-(rps|rpm|connections|burst-multiplier|req-status-code)|^\s*rate_limit\b|\brateLimit:\s*$|\bstick-table\b|\bdeny_status\b' "${ROOTS[@]}"
rg -n --pcre2 "${E[@]}" "${X[@]}" '\bmax_fails=\d|\bfail_timeout=|^\s*(health_uri|health_path|health_interval|fail_duration|unhealthy_status)\s|\bhealthCheck:\s*$|^\s*option\s+httpchk\b|^\s*server\s+\S+\s+\S+[^\n]*\bcheck\b|\b(health_checks|outlier_detection):' "${ROOTS[@]}"
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*(gzip|gzip_types|gzip_proxied|brotli|brotli_types)\s|^\s*encode\s+\w|\b(use-gzip|enable-brotli|gzip-types)\b|^\s*compression\s|\bcompress:\s*' "${ROOTS[@]}"
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*(worker_shutdown_timeout|grace_period|shutdown_delay)\s+\S+|\b(hard-stop-after|graceTimeOut|requestAcceptGraceTimeout|drain_timeout|worker-shutdown-timeout|drainListeners)\b' "${ROOTS[@]}"
# 13. Does the deploy step validate the edge config (13a reads .github/ with --hidden; .git/ and installed AI-tool trees stay out),
echo '# 13 Does the deploy step validate the edge config (13a reads .github/ with --hidden; .git/ and installed AI-tool t'
#     and which loaders fail silently (13b: a `--watch` flag after a space, quote, `[` or comma — `\b` cannot precede `-`)?
rg -n --hidden --pcre2 -g '*.{yml,yaml,sh,bash,mk}' -g 'Makefile' -g 'Dockerfile*' -g 'Justfile' "${X[@]}" -g "$AD" '\bnginx\s+-t\b|\bcaddy\s+(validate|adapt)\b|\bhaproxy\s+-c\b|\benvoy\b[^\n]*--mode\s+validate|\btraefik\b[^\n]*(healthcheck|--configFile)|\bcaddy\s+list-modules\b' "${ROOTS[@]}"
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*providers:\s*$|--providers\.(file|kubernetes\w*)|\bwatch:\s*true|^\s*admin\s+off\b|(?:^|[\s\x22\x27\[,])--watch\b|^\s*import\s+/' "${ROOTS[@]}"
# 14. HTTP/3 vs the LB protocol; on-demand TLS; the controller inventory (E20 reads inventory-platform.tsv).
echo '# 14 HTTP/3 vs the LB protocol; on-demand TLS; the controller inventory (E20 reads inventory-platform.tsv).'
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*protocols\s+\S|^\s*(on_demand|on_demand_tls)\b|^\s*(ask|permission)\s+\S|\blisten\s[^;]*\bquic\b|\bhttp3\b|loadbalancer-protocol|aws-load-balancer-type' "${ROOTS[@]}"
# 15. Access logs: format, request id, upstream timing, exclusions.
echo '# 15 Access logs: format, request id, upstream timing, exclusions.'
rg -n --pcre2 "${E[@]}" "${X[@]}" '^\s*(log_format|access_log)\s|^\s*log(\s+\w+)?\s*\{?$|^\s*(log_skip|log_append|skip_log)\b|\baccessLog:|\blog-format-(upstream|escape-json)\b|\bgenerate-request-id\b|\$request_id\b|\{http\.request\.uuid\}|X-Request-Id|\boption\s+httplog\b|\bcapture\s+request\s+header\b|\baccess_log_format\b' "${ROOTS[@]}"
