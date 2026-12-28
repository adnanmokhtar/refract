---
name: websocket-fanout
description: "Pattern: WebSocket gateway + Redis pub/sub fanout"
kind: ai-pattern
---

# Pattern: WebSocket gateway + Redis pub/sub fanout

When both sides speak, or many people watch the same thing change, over more than one server instance. Only the server speaks: server-sent events. One long answer: the streaming-delivery domain. Polling every half minute is enough: poll.

```
use-case → commit + outbox → RealtimeService.publish(tenant, channel, event)
        → number and buffer (Redis) → adapter → every instance → rooms → clients
```

Features call `RealtimeService` only; nothing else touches the server object. In Socket.IO:

- **Authentication** in `io.use`, which runs before `connection` and any message, from `handshake.auth.token`. Browsers cannot set headers on a WebSocket: use this, the cookie, or a short-lived one-time ticket.
- **On connection** join `t:<tenant>:u:<user>`, so `io.in(room).disconnectSockets(true)` ends that person's sockets on every instance when access changes. Set a timer that disconnects when the token expires.
- **`watch` message**: validate, check the room count, check access to the record, build the room name on the server, **join first, then read the buffer**, and answer `{ missed, seq }` or `{ reload: true }`. The other order leaves a gap.
- **Publish**: one Lua script numbers, stores, trims and expires; then `io.to(room).emit`.
- Sending "order 42 changed" and letting the client load it checks access again, and order matters less.

**Client**: keep `lastSeq` **per room**; one number for all rooms loses messages. Apply `missed` and live messages in number order and skip those already seen; a live one can arrive first. On `reload`, or a number that skips, fetch the state over HTTP. The token comes from a function, so a reconnect sends a fresh one.

## What each part does not give you

- **Redis pub/sub** drops messages while an instance is disconnected; the buffer or a reload covers it. Socket.IO's own connection recovery needs the Redis **Streams** adapter.
- **Sticky sessions** are needed for Socket.IO's polling fallback, not with `transports: ['websocket']`.
- **Slow clients**: with `ws`, check `bufferedAmount` before each send. In Socket.IO, use `volatile` for values that are soon replaced and watch the engine's write buffer. "Not writable this moment" is normal, not slow.
- **Heartbeat**: Socket.IO pings by default. A bare `ws` server does not.
- **Shutdown**: stop accepting, tell clients to reconnect, spread the closing over time.
- **Presence** is shown only to people who may join the channel.

## Server-sent events

`EventSource` cannot send headers: use the cookie. Send `id:` and honour `Last-Event-ID`. Write a comment line regularly, turn proxy buffering off, and stop on `close`. One shared Redis subscription per process, not one per client. Over HTTP/1.1 a browser allows about six connections per host, all tabs together.

Prove: `/test-realtime` on two instances; access removed while connected; ten seconds offline during updates, and the screen ends right.
