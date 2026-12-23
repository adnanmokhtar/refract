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
name: frontend-principles
description: "Front-end code: data, text, states, access, speed"
kind: rule
pack: frontend
severity: must
applies-to: frontend-track, every-code-writing-task-in-frontend
---

# Frontend principles

## Must

- Props, events, state and service types are written out. `unknown` only where data is parsed.
- Data is read in a hook, service or store, never in a component's body; through the project's client and query cache, with a refresh after each write and a cancel on leaving.
- Every text is a key in every declared language.
- Native elements first. Every input has a label, every icon button a name, focus is visible.
- Every page and risky part shows loading (its own size), empty, and an error with a retry. An error is never drawn as empty.
- A server module with a secret or a database call cannot be imported by the browser (`server-only`, `.server`). A hook that needs a `Suspense` boundary has one above it.
- Lists past about 100 rows are windowed. Pages and heavy parts load when needed; links prefetch.
- The main image loads first, never lazily; every image has a size; fonts set `font-display`.
- A public page has its own title, canonical and server content.
- A credential, card, national number, health record or outside token is held as a reference: `/add-crud-page` § Data-sensitivity gate.

## Must not

- Raw HTML without a sanitiser. Logic in templates. Side effects while drawing.
- A store changed outside its actions, or one store for unrelated things.
- A second styling system, metadata tool or HTTP client. Colours and spaces outside the tokens.
- `console.log`, an `unload` listener, mock or development code in a shipped file.
- A speed number that was not measured: say `UNKNOWN`.

Depth: `ai/patterns/`. To check: `/frontend-audit`.
