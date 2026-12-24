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
name: infra-principles
description: Infrastructure Principles
kind: rule
pack: infrastructure
severity: must
applies-to: infrastructure-track, every-code-writing-task-in-infrastructure
---

# Infrastructure Principles

> **Hard rule.** Images run from an immutable digest or git-SHA tag, as non-root, with health checks, a CPU request, a memory request and a memory limit. Secrets come from a manager. Every stateful store has a tested restore.

## Must

- Simplest thing that fits: a VM with a supervisor and a proxy is valid.
- Readiness and liveness on every service.
- Memory limit equal to the request unless measured. A missing CPU limit is not a defect.
- TLS everywhere, renewed automatically.
- Secrets mounted as files, not env vars.
- State on managed or object storage, never on container disk.
- Stateful stores: automated backup, point-in-time recovery, declared RPO/RTO, restore drilled on schedule. No fresh drill: BLOCK.
- Datastores private; no `0.0.0.0/0` or `::/0` on non-public ports; default-deny network policy.
- Versions looked up at the vendor, never recalled.
- Infrastructure is code, reviewed, provider lock file committed, scheduled plan for drift.
- Disruption budget only at two or more replicas (`THR-K8S-PROD-FLOOR`).
- Autoscalers have `min` and `max`; environments have a budget alert.
- Images scanned in CI; signatures verified at admission.

## Must not

- Commit secrets, base64 included.
- Apply to production from a laptop.
- Grant `*` verbs or resources to a service account.
- Leave one point of failure on a path that earns money.

Checks: `/infra-audit`. Tools: `STACK.md § Enforcement tooling`.
