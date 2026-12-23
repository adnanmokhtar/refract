---
name: websocket-fanout
description: "Pattern: WebSocket gateway + Redis pub/sub fanout"
kind: ai-pattern
---

# Pattern: WebSocket gateway + Redis pub/sub fanout

**Use it** when both sides speak, or many people watch the same thing change, over more than one server instance.

**Not** when polling every half minute is enough; when only the server speaks (server-sent events: plain HTTP, reconnects by itself); for voice or games (WebRTC); for streaming one long answer (streaming-delivery domain).

## Shape

```
use-case → commit + outbox → RealtimeService.publish(tenant, channel, event)
        → number and buffer (Redis) → adapter → every instance → rooms → clients
```

Features call `RealtimeService` only; nothing else touches the server object.

## Example: Socket.IO

```ts
io.adapter(createAdapter(pub, sub));

io.use(async (socket, next) => {                       // runs before "connection" and any message
  try {
    const c = await auth.verify(socket.handshake.auth.token);
    socket.data = { userId: c.sub, tenantId: c.tenantId, exp: c.exp };
    next();
  } catch { next(new Error('unauthorized')); }
});

io.on('connection', (socket) => {
  const { userId, tenantId, exp } = socket.data;
  socket.join(`t:${tenantId}:u:${userId}`);            // lets us find this person's sockets later
  const end = setTimeout(() => socket.disconnect(true), exp * 1000 - Date.now());
  socket.on('disconnect', () => clearTimeout(end));

  socket.on('watch', async (raw, ack) => {
    const m = Watch.safeParse(raw);                    // { topic: 'order', id, lastSeq? }
    if (!m.success) return ack?.({ error: 'invalid' });
    if (socket.rooms.size > MAX_ROOMS) return ack?.({ error: 'too_many' });
    if (!(await access.canRead(socket.data, m.data.topic, m.data.id))) return ack?.({ error: 'forbidden' });
    const room = `t:${tenantId}:${m.data.topic}:${m.data.id}`;   // the server builds the name
    await socket.join(room);                           // join first, then read the buffer: no gap
    ack?.(await buffer.since(room, m.data.lastSeq));   // { missed: [...], seq } or { reload: true }
  });
});

export async function publish(tenantId: string, topic: string, id: string, event: object) {
  const room = `t:${tenantId}:${topic}:${id}`;
  const seq = await buffer.append(room, event);        // one Lua script: number + store + trim + expire
  io.to(room).emit('event', { room, seq, ...event });
}

export const onAccessChanged = (tenantId: string, userId: string) =>
  io.in(`t:${tenantId}:u:${userId}`).disconnectSockets(true);    // works across instances
```

**Client**: keep `lastSeq` **per room**; one number for all rooms loses messages. After `watch`, apply `missed` and live messages in number order and skip those already seen; a live one can arrive first. On `reload`, or a number that skips, fetch the state over HTTP. Tokens come from a function, so a reconnect sends a fresh one.

## What each part does not give you

- **Redis pub/sub** drops messages while an instance is disconnected; the buffer or a reload covers it. Socket.IO's own connection recovery needs the Redis **Streams** adapter.
- **Sticky sessions** are needed for Socket.IO's polling fallback, not with `transports: ['websocket']`.
- **Slow clients**: with `ws`, check `bufferedAmount` before each send. In Socket.IO, use `volatile` for values that are soon replaced and watch the engine's write buffer. "Not writable this moment" is normal, not slow.
- **Heartbeat**: Socket.IO pings by default. A bare `ws` server does not.

## Server-sent events

`EventSource` cannot send headers: use the cookie. Send `id:` and honour `Last-Event-ID`. Write a comment line regularly, turn proxy buffering off, and stop on `close`. Use one shared Redis subscription per process, not one per client. Over HTTP/1.1 a browser allows about six connections per host, all tabs together.

## Prove it

- `/test-realtime` on two instances.
- Another tenant's id, and a record this role cannot see: refused.
- Remove access while connected: messages stop.
- Ten seconds offline during updates: the screen ends right.
- Deploy with many clients: they return spread out.
