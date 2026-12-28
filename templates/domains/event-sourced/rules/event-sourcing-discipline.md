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
name: event-sourcing-discipline
description: Event sourcing discipline
kind: rule
---

# Event sourcing

- **A stored event is never edited or deleted**, not for privacy either: encrypt personal fields per person and destroy the key.
- **Every append checks the version it decided on.** On a clash load and decide again; never resend the old events.
- **Old shapes stay readable**: a renamed, removed or re-meant field is a new version with a pure upcaster, tested on real old events.
- **`position > last` on a serial loses events**: a slow transaction commits behind the reader.
- Views and `apply` never mail, call out or read the clock: a rebuild does it again.
- An unknown event stops the view.
- Rules that must hold are not decided from a view.

How: `ai/patterns/event-store.md`. Rebuild: `/replay-projection`.
