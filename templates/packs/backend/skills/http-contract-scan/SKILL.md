---
name: http-contract-scan
description: "Use when asked to audit, review or check an API's endpoints, status codes, pagination, idempotency or OpenAPI spec, or when a client got a wrong status, a duplicate or a missing page row. Finds routes and outbound calls that answer wrongly. Read-only."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: http-contract-scan

Finds endpoints that answer with the wrong status, method, page, batch result or spec, and outbound calls whose response is mishandled.

## Run

1. **List every route**, then the shared parts: list helper, idempotency store, response interceptor, HTTP client. With a shell: `bash <this skill's folder>/scripts/http-contract-scan.sh <server roots>` from the repository root. `HC<class>` lines are hits; a failed lane was not looked at. No shell, or about 40 files or fewer: read every file whole.
2. **Open the list of each stack found**: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm-dotnet](references/jvm-dotnet.md), [ruby-php](references/ruby-php.md), [rust](references/rust.md), [graphql](references/graphql.md). `references/tools.md` only when oasdiff, Schemathesis, Prism or golangci-lint can run here.
3. **Take each route by its kind.** Create: §1, §6. List: §7. Read one: §2, §4. Change: §2, §5, §6. Bulk: §8. Upload: §13. Outbound call: §12. A quiet search clears nothing.
4. A wrong shared part is one finding with its call sites counted; a right one clears its callers, not the routes that go round it.

Report when the route is mounted, nothing shared handles it, and you can name the request and the wrong answer. Cite what says otherwise: the spec, `ai/api-conventions.md`, a sibling, or HTTP itself. A framework default of the declared version is evidence. A gap every client meets is a finding even at low severity, not a style note. One link unread: print the row as unconfirmed with the request that settles it.

## Classes

**§1 Create and action status.** Ask each create: does it answer 201, and does it send a `Location` that opens the new row? Frameworks set neither for you, except where the reference says so. An action (login, verify, search, approve) answers 200, not a framework's 201 default. An async create answers 202 with a status URL. A 204 that builds a body loses it. Safe: the protocol fixes the answer (OAuth client registration). Prove (V328): POST, then GET the `Location`. Low to medium.

**§2 Missing resource answered as success.** An unknown id reaches a 2xx with `null` or an empty body. Follow the call down: a throw in the service, use case or repository clears it. Safe: `null` is a documented absence ("no open shift"). Prove (V329): GET a random id, expect 404. High.

**§3 Method and media type.** A catch-all body parser gives every route `{}` for any type, or a wrong type is acted on with a 2xx. Safe: a uniform, documented 404 for an unknown method; a raw parser scoped to webhooks. Prove (V331): send `text/plain` to a JSON route, expect 415. Low; medium when acted on.

**§4 Unsafe GET or HEAD.** The handler changes business state: cancel, approve, unsubscribe, a queued job, a sent message. Prefetchers and retries will fire it. Safe: an audit row, a counter, a cache fill, an OAuth callback. A Django `path()` accepts every method unless the view restricts it. Prove (V332): two GETs, no row changes. High.

**§5 PUT and PATCH.** PATCH wipes or resets an omitted field (an update DTO with a default value, a full-object save); PUT merges where the spec says replace; a patch list half applies. Safe: defaults on a create or query DTO; PUT documented as partial. Prove (V333): send one field, compare the rest. Medium; high when data is wiped.

**§6 Idempotency-Key.** Read the store part by part. Wrong: the stored key omits the tenant or caller, so one principal gets another's answer; a different body with the same key returns the first answer; two concurrent requests both run; an expired claim runs again; the key is stored before validation. Safe: a PUT to a client-chosen id. Prove (V334): same key twice, with another body, in parallel, as another user. High.

**§7 Pagination.** Ask each list a client pages: which order does it use, and where is that written? No order, or an order that ends in a column that is not unique, skips or repeats rows between pages. Is the page size held to a maximum? Does the total use the same filter? Does the cursor carry every sort key? Safe: a helper or model default that ends in the id; a drain whose rows leave the filter; a top-N with no page. Prove (V335): equal sort keys, walk all pages, each id once. Medium; high for exports and sync.

**§8 Batch.** A loop catches per item and answers one success while some items failed, or results do not line up with the input, or an "all or nothing" batch commits per item. Safe: a documented 207 or per-item results by index. Prove (V336): valid, invalid, valid. Medium; high when callers retry the whole batch.

**§9 Deprecation.** `Deprecation` is `@<epoch seconds>`, `Sunset` an HTTP date not earlier than it, and the spec marks the same operations. Prove (V337). Low.

**§10 Spec drift.** The spec and the server disagree on required, enum, status or a field; or the gate cannot fail: `oasdiff breaking` without `--fail-on ERR` exits 0, `oasdiff changelog` never fails, and the baseline is overwritten before the diff. No committed spec: say so, and point to `api-snapshot`. Prove (V338). High.

**§11 Router and framework traps.** See the reference: route syntax a major version rejects at boot, a nested query filter that silently does nothing, a hook that reads the body too early or misses sibling routes, a per-request loader created once for the process, one `null` that blanks a whole list. Prove (V346, V357). Blocker at boot; high for an unfiltered list.

**§12 Outbound response.** A body never closed on some path; a streamed response opened outside a `with` or `finally`; a POST that follows a redirect, becomes a GET and "succeeds". Safe: the shared client refuses redirects. Prove (V354, V355): more calls than the pool holds; a stub that answers 302. Medium.

**§13 Multipart.** A decision reads a form field that may arrive after the file; an upload is marked complete in a `finally`, or before received bytes are compared with the declared size. Safe: the parser buffers all parts first. Prove (V356): file first and file last; abort halfway. Medium.

## Another skill's class

Who may call a route, leaks and size caps are security's; outbound timeouts are performance's; retry rules are distributed-systems'; N+1 is database's; naming differences are `api-consistency-audit`'s. One line naming the owner; if its pack is not installed, report it here as an ordinary finding.

## Output

```
http-contract-scan: <framework version> · <n> routes · script | read by hand
<file:line>  <severity>  §<n>  <request> → <wrong answer>; expected <answer> (<contract source>). Fix: <in the project's own helper>. Proof: <V-number: ran | not run>
Unconfirmed: <file:line>  §<n>  <the open link and the request that settles it>
§1 checked (<hits> → <findings>) · §2 … · §13 …     (or N/A <reason> · not run <reason> · unread <n> hits)
```

Print all thirteen. Never hide a row instead of fixing it: `--fail-on` removed, 201 on an action to pass a test, a catch-all parser over a 415.
