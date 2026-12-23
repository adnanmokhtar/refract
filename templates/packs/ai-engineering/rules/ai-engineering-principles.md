---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
  - "**/{prompts,prompt,evals,eval}/**"
  - "**/*.{prompt,prompty,ipynb}"
paths-origin: pack-default-515e9eca
name: ai-engineering-principles
description: AI / LLM Engineering Principles
kind: rule
pack: ai-engineering
severity: must
applies-to: ai-engineering-track, every-code-writing-task-touching-an-llm
---

# AI / LLM Engineering Principles

> **Hard rule.** Model output and retrieved text are untrusted input. No LLM feature ships without an eval that can fail. Every call has an output cap, a deadline and a logged cost, and goes through the gateway. Data comes from a schema, never from a pattern on prose. No loop runs without a limit.

## Must

- **AI-1** Check and encode model output for where it goes (HTML, SQL, shell, path, tool) before use. A tool that writes, deletes, pays or sends passes a gate in code and acts once.
- **AI-2** A prompt, model or retrieval change runs the eval set in CI and fails below the threshold.
- **AI-3** Output cap, bounded input, a deadline under the caller's, retries in one layer. A loop stops on steps and on tokens, money or time.
- **AI-4** The provider's schema mode, strict where it exists, then a check in code. Read the stop reason before you parse, save, show, run or charge.
- **AI-5** Send only parameters this exact model accepts. A claim about a provider carries its page and date.
- **AI-6** Retrieval filters tenant and permission inside the store, and its recall is measured with that filter on.
- **AI-7** Prompts are versioned; the version is on the log, the usage row and the cache key.
- **AI-8** No provider SDK outside the gateway.
- **AI-9** Personal data and secrets are removed before the provider and the log.

Training a model comes last, after prompt and retrieval were measured.

Patterns: `ai/patterns/llm-gateway.md`, `prompt-engineering.md`, `evals.md`, `agent-design.md`, `rag-pipeline.md`. Audit: `/ai-audit`. Security of the same code: `@llm-security-reviewer`.
