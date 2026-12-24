---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
  - "**/{Makefile,Justfile,Taskfile}*"
paths-origin: pack-default-debd489e
name: quality-principles
description: What the pack adds to code-quality.md
kind: rule
pack: code-quality
severity: must
applies-to: code-quality-track
extends: repo-baseline/.claude/rules/code-quality.md
---

# Code quality: the pack's additions

## Must

- A function, class or file has one reason to change, and a name that says what it holds.
- Functions fit the linter's cap (`THR-FN-LEN`); no cap, advice only. Length is a finding only with harm shown: churn, an untested branch, a hidden defect.
- A named error type per domain concept; a rethrow keeps the cause.
- Every failure ends one way: propagate, bounded retry, compensate, or degrade visibly. Dropped, reported as success or returned as an empty result is a defect.
- Validate inputs at every trust boundary, a storage read included.
- Trace inputs, outputs and callers before changing logic.

## Must not

- `any`, `as T` or `!` on outside data without a runtime check.
- A breakpoint left in. A comment that repeats the line or names a ticket.
- A suppression (`eslint-disable`, `@ts-ignore`, `# noqa`) without its rule id and why it is safe.
- A shim for code that never shipped.

## Should

- Reuse the copy that exists; extract at the third (`THR-DRY`). Fix every copy in the same change.
- Business logic pure, side effects at the edge.
- Boy Scout Rule applies only to lines this change already touches.

For an audit or CI: `.claude/templates/snippets/quality-principles-full.md`.
