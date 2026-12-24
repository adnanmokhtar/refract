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
name: mobile-principles
description: Mobile Principles
kind: rule
pack: mobile
severity: must
applies-to: mobile-track, every-code-writing-task-in-mobile
---

# Mobile Principles

> **Hard rule.** The phone can kill the app, refuse a permission, stop background work and keep an old version for years. Secrets MUST live in Keychain or Keystore. Every network call MUST have a timeout and an error the user sees. No platform number without the page that publishes it.

## Must

- What the user typed survives the process being killed: saved state or a stored draft, not a store or a ViewModel.
- "Saved" is shown after the write is on disk. A write that may be sent twice carries one key.
- Ask for a permission on the action that needs it, say why, check at every use, and work without it.
- Background work goes to the platform's scheduler; nobody promises how long it runs. A foreground service declares its type.
- Values from links, push and storage are checked before use.
- The push token is removed at logout, with every cache and queue of that person.
- Every control has a name and a role; targets are 44 pt on iOS, 48 dp on Android; text can grow.
- Crash symbols are uploaded with each release. Privacy declarations match the code.
- Budgets (start, frames, memory, size) are written before measuring, on a named low-end device.

## Must not

- Put a server address, a key or a secret in the code.
- Block the main thread with file, database or parsing work.
- Call it proved on a simulator with the app open, or on the best phone.

More: `ai/patterns/`, `.claude/references/<framework>.md`, `render-discipline.md`. Store dates: `store-compliance-scan`.
