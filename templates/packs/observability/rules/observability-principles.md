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
name: observability-principles
description: Observability Principles
kind: rule
pack: observability
severity: must
applies-to: observability-track, every-code-writing-task-in-observability
---

# Observability Principles

> **Hard rule.** A new endpoint, job or consumer ships with a structured log line carrying the request id, a rate, error and duration metric, a trace span, and an alert or a written reason for none. Secrets and personal data never reach a log, span or label. A user, request or email id is never a metric label.

## Must

- The request or trace id comes from the caller or is made at the edge, and follows into every log line, call, queue message and job. `trace_id` and `span_id` keep those names.
- The project's logger with fields, in the sibling's case style. Levels by `THR-LOG-LEVEL`: a recovered failure is `warn`. A failure logs the error itself, with its stack.
- Durations are histograms in seconds. A label is allowed once its series are counted: distinct values multiplied, times replicas.
- Attribute names are the current OpenTelemetry ones: `ai/patterns/tracing.md`.
- An alert names a symptom, an owner, a severity and a runbook. No runbook: a ticket, not a page.
- A critical service has an SLO with multi-window burn alerts: `ai/patterns/slo.md`.

## Must not

- Print to stdout, or log a whole user, request or response.
- Call a hash of an email or id redaction.
- Page on CPU or queue depth when users feel latency or errors.
- Trust a head sampler to keep errors.
- Add a metric nobody reads.

Enforcement: `STACK.md § Enforcement`. Audit: `/obs-audit`.
