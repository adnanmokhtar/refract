---
name: endpoint-test-method
description: "Use when asked to call, try or prove a route on the running local server, after a change to its handler, DTO, guard or filter, or when a screen gets an unexpected answer: sends the requests and compares status, headers and every field with the code."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# endpoint-test-method

Sends real requests to a local server and compares what comes back with what the code declares. "200, looks fine" is not a result.

## Safety

- Only `localhost`, `127.0.0.1`, `::1`, or a tunnel the user named in this session. Any other host: refuse.
- Development credentials only (`.env.local`, `.env.dev`). Never a file or key that says production. Never print a token.
- Print each `curl` so it can be repeated, with the token as `$DEV_JWT`.
- Read the port from the project (`CLAUDE.md`, scripts, compose). Not running: start it where the project's own page says you may, else ask the user to.

## Steps

1. Read the handler, its guards, the request DTO, the response DTO and the error handler. Write down the least valid body, every field that should come back, and the status of each failure with the line that sets it.
2. Send:
   ```bash
   curl -sS -D "$TMPDIR/h" -o "$TMPDIR/b" -w 'status=%{http_code} time=%{time_total}\n' -X POST "$BASE/orders" \
     -H 'Content-Type: application/json' -H "Authorization: Bearer $DEV_JWT" -d '<body>'
   cat "$TMPDIR/h"; jq . "$TMPDIR/b"
   ```
3. Run the five cases always:

| # | Case | Pass |
|---|---|---|
| 1 | valid | the declared status; every DTO field, with its type; nothing extra. A write is read back through the route a screen uses. A create's `Location` opens it |
| 2 | invalid body: a required field missing, then an optional one set to `null` | the status the error handler gives a refused DTO (cite the line), naming the field; never 500 |
| 3 | no sign-in | 401 |
| 4 | another tenant's or user's own token on this row | 404 or 403. A 200 is a leak. Never choose the tenant with a header |
| 5 | the same request twice (with `Idempotency-Key` where the route takes one) | one row; the same answer |

4. Run each of these when the code declares it:

| Declares | Send | Pass |
|---|---|---|
| a role or permission | a signed-in user without it | 403 |
| a rate limit of N | N + 1 calls | the last is 429 with `Retry-After` |
| `ETag` | the read again with `If-None-Match`; a write with an old `If-Match` | 304 with no body; 412 |
| 202 | follow its `Location` | a job with a declared state |
| a stream | read to the end | the declared type, an end marker; the server stops when you leave |
| paging | two pages; a size above the maximum | no row twice, none missing; the size is cut |
| filters, sorts | each one | the result changes; an unknown one is not ignored in silence |
| soft delete | read a deleted row | 404 |

A case left out is written `not run: <why>`.

## Output

```
## <METHOD path>   <base url> (local)
| # | Case | Status | Seen | Result |
| 1 | valid | 201 | all 9 fields; read back by GET | PASS |
| 4 | other tenant | 200 | returned their row | LEAK |
Bugs: <case>: <what came back>, expected <…> (<path:line>)
Commands: <each curl>
Verdict: PASS | FAIL | LEAK
```

An edit that does not show in the answer: the server is old; restart it before you judge. A 500 with no body: `log-tail-method` with the request's id. Development settings that skip a guard do not excuse case 4.
