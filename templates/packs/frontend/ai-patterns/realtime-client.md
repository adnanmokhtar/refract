---
name: realtime-client
description: "Pattern: consuming a live server stream. Use when a WebSocket, SSE, Socket.IO or hosted channel is added, or live data stops, doubles or drifts: reconnect, heartbeat, fresh token, dedupe, load, cache, close."
kind: ai-pattern
pack: frontend
---

# Pattern: Realtime Client

> **Hard rule:** a live connection has a whole life: connect, authenticate, heartbeat, reconnect with growing random waits, close with its owner. Each message is applied once and lands in the query cache. A bare `new WebSocket(url)` is forbidden.

If a refetch on focus or every so often is fresh enough, use that. One-way data: SSE, which reconnects and resumes with `Last-Event-ID` by itself (headers need a fetch-based client). Use the project's client or SDK; add no second.

## The life

- **Reconnect:** `min(cap, base * 2^n)` plus a random part. Without it every client returns at the same second. Set `n` back to 0 only after open **and** authenticated.
- **Heartbeat:** a dead socket can stay "open" with no event. Ping, expect a pong in time, else reconnect.
- **Token:** in the handshake, never as the first message. Get a fresh one before each reconnect: an old token fails hours later and the screen just stops (Socket.IO: set `auth` as a function). Show "sign in again" apart from "no network".
- **After a gap:** ask for what was missed (last id), or refetch. Socket.IO recovers only if the server turns it on.
- **Close:** with the view that opened it; a shared connection closes with its last user, and at logout.
- **Status:** the user sees live, reconnecting or offline.

```ts
socket.onmessage = (raw) => {
  const event = parseEvent(raw.data);            // validated: it came from outside
  if (event.seq <= lastSeq) return;              // delivery is at least once
  lastSeq = event.seq;
  pending.set(event.orderId, event);             // keep the newest per record
  frame ??= requestAnimationFrame(flush);        // one draw per frame
};
function flush() {
  frame = undefined;
  for (const [id, e] of pending) queryClient.setQueryData(['order', id], (old) => apply(old, e));
  pending.clear();
}
```

- **Cache:** change the cached record, or invalidate it when the event only says "something changed". Never a second copy in local state.
- **Own changes shown at once** carry a client id; the server's echo replaces them.
- **Sent is not received:** show an action as done only after the server's answer. Actions made offline wait in a queue with ids, so a resend is applied once.
- **Too fast to draw:** a queue with a limit that drops the oldest.

## Detectors (cite-or-halt)

Name the client first. **1, 3 and 4 do not apply when the SDK owns that step:** `dismiss` and cite the SDK.

1. No reconnect. 2. Not closed in the cleanup. 3. No heartbeat on a WebSocket. 4. Old token on reconnect: address or token built once. 5. No dedupe before a count, an added row or a notice. 6. A draw per message on a fast stream. 7. Local copy beside a query for the same record.

## Closure verbs

`report-with-fix` · `halt-handoff` (delivery: backend; draw cost: performance) · `dismiss` (the SDK owns it; cite it) · `halt-missing-cite`.
