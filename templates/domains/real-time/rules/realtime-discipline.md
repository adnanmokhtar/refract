---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
paths-origin: pack-default-4a839a9c
name: realtime-discipline
description: Real-time discipline
kind: rule
---

# Real-time connections

> **Hard rule.** A connection proves who it is before any message is handled, joins only channels the server checked, and never receives another tenant's data. Every connection has a bounded send queue and a heartbeat. No long-lived token travels in a URL.

## Must

- **Authenticate during the handshake**, not in a connect handler that runs while messages already arrive. Browsers cannot set headers on a WebSocket: use the session cookie, the library's auth payload, or a short-lived one-time ticket.
- **Check `Origin` when a cookie authenticates.** Browsers let any site open a socket with your user's cookie.
- **Check every join and every client message on the server.** The channel name is a request, not a right. Same tenant is not enough: check the role and the record.
- **End access when it ends.** On sign-out, revoked permission or expired token, leave the rooms or disconnect. A socket outlives the session that opened it.
- **Send through one service that takes a tenant and a channel.** A bare `io.emit()` reaches every customer at once.
- **Send after the database commit**, from the outbox where one exists. Before it, clients refetch old data or hear of something rolled back.
- **Share events between instances** (Redis adapter, NATS, a managed service). An in-process emitter reaches only its own clients, and works in development.
- **Bound the send queue per connection.** When full: drop what a newer message replaces, or disconnect. One slow phone can fill the server's memory.
- **Send heartbeats** more often than the shortest proxy timeout on the path, and close silent connections.
- **Number messages per channel** and let a client ask from its last number. If the gap is gone, say so and let it load the state again. A missed message nobody knows about is a wrong screen.
- **Reconnect with growing, random delays**, or every deploy makes all clients return at once.
- **Limit** connections per user and address, joins per connection, message size and rate.
- **Validate client messages** like a request body.

## Must not

- Treat the socket as the record: anything that matters is also stored and can be loaded.
- Promise order or delivery the code does not enforce.
- Show who is online to people who cannot join the channel.
- Hold a transaction or lock for the life of a connection.
- Log message bodies.

## Should

- Use server-sent events when only the server speaks.
- Send "order 42 changed" and let the client load it: access is then checked again, and order matters less.
- On shutdown stop accepting, tell clients to reconnect, spread the closing over time.
- Measure open connections, drops by reason, queue depth and delivery delay.

Example: `ai/patterns/websocket-fanout.md`. Prove it: `/test-realtime`.
