---
name: response-streaming
description: 'Pattern: Response Streaming (large results, NDJSON / SSE / chunked, mid-stream errors & backpressure)'
kind: ai-pattern
pack: backend
---

# Pattern: Response streaming

> **Hard rule:** an answer that grows with the data is streamed, never held whole in memory. After the first byte no `500` can be sent, so the stream says how it ended; it stops when the client leaves.

**Not for** a page of rows (`pagination.md`), a result useless in part (a cap, or a job), or a connection that outlives the request (`@websocket-engineer`).

Records: NDJSON (`application/x-ndjson`). Events or model tokens: SSE (`text/event-stream`). Opaque bytes: a plain body; `Transfer-Encoding: chunked` exists only in HTTP/1.1, so do not set it yourself.

```ts
try {
  for await (const row of repo.iterate({ after: cursor, signal })) {          // keyset, not OFFSET
    if (!res.write(JSON.stringify(row) + '\n')) await once(res, 'drain');     // at the client's speed
  }
  res.write('{"end":true}\n');
} catch (e) {
  if (!signal.aborted) res.write(JSON.stringify({ error: { code: codeOf(e) } }) + '\n');
} finally { res.end(); }
```

- **The end is always marked**: a last record, an SSE `event: error`, or a trailer. The client treats a missing end as failure.
- **Two timeouts**, idle and total. The client leaving cancels the query and any upstream call, through every proxy on the way.
- **Speed**: Node waits for `drain`; async generators (ASGI, .NET) wait by themselves; Go flushes and watches `r.Context()`; Rails closes in `ensure`.
- **Model output**: cap the tokens; record tokens and cost on the cancelled path too; decide whether a half answer is thrown away or stored and marked partial.

## Detectors

1 everything loaded, then sent (name the row source) · 2 no timeout, or no cancel on leaving · 3 no end marker · 4 a model stream with no cap or no cost record on every path · 5 `OFFSET` as the source.
