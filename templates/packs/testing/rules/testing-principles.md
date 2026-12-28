---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
  - "**/*.{snap,feature}"
  - "**/{Makefile,Justfile,Taskfile}*"
paths-origin: pack-default-482709ec
name: testing-principles
description: Testing Principles
kind: rule
pack: testing
severity: must
applies-to: testing-track, every-code-writing-task-in-testing
---

# Testing Principles

**A test must fail when the behaviour breaks.** Check it: break the code, see red, put it back.

## Must

- Every fixed bug ships with a test that fails on the old code.
- Prove each behaviour once, at the lowest level that can prove it.
- Assert the outcome: a value, a saved row, a refusal. Expected values come from the spec, never from the code's output.
- Wrong user and wrong tenant have their own tests, beside the normal case.
- Freeze time, seed random values, reset state between tests.
- Fake only at the edges the project owns (HTTP, database, queue, clock).
- Add the case where the subject is already tested; no near-copy.

## Must not

- `.only` in the main branch. A skip or `xfail` without owner, reason and delete-by date (`THR-TODO`).
- A fixed sleep, a real network call, a retry that hides a flake, `--forceExit`.
- The code under test mocked. A test branch in shipped code. A snapshot as the only check of logic.
- Delete or loosen a test for auth, permission, tenant, money or a migration to tidy the suite.
- Chase a coverage number. Coverage (`THR-COVERAGE`) and killed mutants (`THR-MUTATION`) only ratchet up from the project's own baseline.
