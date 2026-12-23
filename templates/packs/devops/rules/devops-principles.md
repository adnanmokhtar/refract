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
name: devops-principles
description: DevOps Principles
kind: rule
pack: devops
severity: must
applies-to: devops-track, every-code-writing-task-in-devops
---

# DevOps Principles

> **Hard rule.** Deploys MUST be zero-downtime, rollback MUST be one command to an earlier immutable image, and migrations MUST be backward-compatible. Secrets in git, `:latest` in prod, hand-edits on production servers and alerts without runbooks are forbidden.

## Must

- Old and new code both run on one schema. Add before the code; remove in a LATER release than the code that stopped using it. Check the migration direction before a rollback.
- Build once. The digest tested and scanned is the one every environment runs. The base image is pinned and still supported.
- Lint, typecheck, test and build are required checks.
- Secrets come from a manager at run time, scoped to the job that needs them.
- JSON logs with a trace id. Every alert names its symptom, runbook and owner.
- Alive and ready are separate signals; alive never depends on another service.

## Must not

- Print secrets in CI logs, or put untrusted text (PR title, branch name) inside a script: pass it through an env var.
- Skip CI on main.
- Cancel a running deploy, migration, infrastructure apply or publish. They queue, one group per environment.
- Migrate a large table at peak.
- Ship build tools, or run as root in the final stage. `USER` is a number (`10001`).

## Should

- Infrastructure is reviewed code, checked for drift.
- Risky changes sit behind a flag with a kill switch and an end date.
- Releases are scanned, listed (SBOM) and signed.

Checklist: `ai/patterns/deployment.md`. Tools: `ai/patterns/cicd-pipeline.md`.
