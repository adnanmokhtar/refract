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

- **Authenticate in the handshake**, before any message is handled. Cookie: check `Origin`, or any site opens a socket as your user. No lasting token in the URL.
- **The server checks every join and message** for user, role and record, and builds the room name with the tenant. A bare `io.emit()` reaches every customer.
- **Lost access closes the socket**: it outlives its session.
- **Send after the commit**, through a bus all instances share.
- **Number messages per channel**, so a client can ask for what it missed or be told to reload. What matters is also stored.
- Bound each send queue; heartbeat faster than the shortest proxy timeout; reconnect with random delays.

How: `ai/patterns/websocket-fanout.md`. Prove: `/test-realtime`.
