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
name: public-api-discipline
description: Public / external API contract discipline
kind: rule
---

# Public / external API contract

Whatever code you do not release can call is a promise, a reachable "internal" route included.

- **A mapper lists every field sent, nested ones too**, or the next column added publishes itself.
- **Also breaking**: stricter checks, another status, error code, default or sort order, a new value in a closed list. That takes a new version and an end date.
- **Every id is checked against the caller's account**, else 404. A valid key proves who calls, not what is theirs.
- **`Idempotency-Key` is reserved before the work**, per account, with a hash of the body.
- Two keys work during rotation; none in a URL.
- CI compares the OpenAPI file with the routes.

How: `ai/patterns/public-api-contract.md`. Check: `/audit-api-contract`.
