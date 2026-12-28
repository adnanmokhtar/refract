---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
  - "**/{Dockerfile,Containerfile,Jenkinsfile,Procfile,Makefile,Vagrantfile,Caddyfile,Tiltfile}*"
  - "**/*.{dockerfile,tf,tfvars,hcl,nomad,sh,bash,ps1,nix,service}"
  - "**/{.github,.gitlab,.circleci,.buildkite,k8s,kubernetes,helm,charts,deploy,deployment,infra,infrastructure,terraform,pulumi,ansible,nginx,docker}/**"
paths-origin: pack-default-7bed019f
name: distributed-principles
description: "What any call, message, job or data copy between services must hold: one writer, bounded retries, effects safe twice, an outbox, a saga with undos."
kind: rule
pack: distributed-systems
severity: must
applies-to: distributed-systems-track, every-code-writing-task-in-distributed-systems
---

# Distributed Systems Principles

> **Hard rule.** One service writes an entity. Every outside call has a timeout inside the caller's budget. One layer of a call chain retries, and what it repeats is safe twice. A change over several services is a saga with an outbox, never a shared database or 2PC.

## Must

- **Every message can come twice.** Save its stable id in the effect's own transaction.
- **Write and tell together:** an outbox row in the same transaction (`ai/patterns/outbox.md`).
- Retries end, wait longer each time with jitter, and only for errors that can pass (`THR-RES-RETRY`, `THR-RES-TIMEOUT`).
- A saga step's undo is registered before the call and is safe twice.
- Queues, pools and fan-out have a limit; when full they refuse.
- The trace id goes through every call, message and job.
- A copy of data has a check that finds and repairs drift.

## Must not

- Call outside, or publish, inside a database transaction.
- Retry a write that has no key the server keeps.
- Catch a network error and go on as if it worked.
- Use a lock for correctness without a fencing number or a guarded write.
- Build a cache key, partition or event filter without the tenant.
- Change an event others read: add a version.

A breaker goes only where a slow dependency can drag others down. Enforcement: `/ds-audit`, contract and replay checks in CI, `chaos-test`.
