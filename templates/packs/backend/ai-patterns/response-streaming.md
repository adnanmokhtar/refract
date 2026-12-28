---
name: response-streaming
description: "Sending a result that grows with the data: NDJSON or SSE, marking the end, timeouts, cancel and backpressure. Not for a page of rows or a connection that outlives the request."
kind: ai-pattern
pack: backend
---

# Pattern: Response streaming

> **Hard rule:** an answer that grows with the data is streamed, never held whole in memory. After the first byte no `500` can be sent, so the stream says how it ended; it stops when the client leaves.

**Not for** a page of rows (`pagination.md`), a result useless in part (a cap, or a job), or a connection that outlives the request (`@websocket-engineer`).

Records: NDJSON (`application/x-ndjson`). Events or model tokens: SSE (`text/event-stream`). Opaque bytes: a plain body; never set `Transfer-Encoding: chunked` yourself.

- **The end is always marked**: a last record, an SSE `event: error`, or a trailer. The client treats a missing end as failure.
- **Two timeouts**, idle and total. The client leaving cancels the query and any upstream call, through every proxy on the way.
- **The source is read by keyset**, not `OFFSET`, and never loaded whole first.
- **Speed**: Node waits for `drain` when `write` returns false; async generators (ASGI, .NET) wait by themselves; Go flushes and watches `r.Context()`; Rails closes in `ensure`.
- **Model output**: cap the tokens; record tokens and cost on the cancelled path too; decide whether a half answer is thrown away or stored and marked partial.
