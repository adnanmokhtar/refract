---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.sql"
paths-origin: pack-default-07e1983f
name: algorithm-principles
description: Algorithm Principles
kind: rule
pack: algorithms
severity: must
applies-to: algorithms-track, every-algorithm-design-or-analysis-task
---

# Algorithm Principles

> **Hard rule.** The input's size sets the budget. Every `O(...)` names the code it came from. No speedup ships without a correctness argument or the test that would catch its failure.

## Must

- **Budget first:** `n ≤ 20` exponential is fine; `n ≤ 5e3` → `O(n²)`; `n ≤ 1e6` → `O(n log n)`; `n ≤ 1e9` or a stream → `O(n)` or less, constant memory. Per request about 1e6 steps. The simplest that fits wins.
- **Right container:** lookup inside a loop → set or map; front removal → deque; k-th or range → heap or tree; work that never changes in the loop → above it.
- **Library first:** its sort, heap, map, search, shuffle. Hand-written needs a stated reason.
- **Know what the algorithm assumes** and where it is guaranteed: sorted by that key, unique key, stable ties, no cycle, a depth limit, a cursor that always moves.
- Report the worst case; count recursion depth and copies in space.
- Float maths: `ai/patterns/numerical-methods.md`. Approximate structures: `ai/patterns/sublinear-structures.md`.

## Must not

- Change output, order or errors under the name of optimization.
- Tune a cold path, or a cost that is not about growth: that is performance's, once measured.

## Enforcement

Review. `/analyze-complexity` finds, `/design-algorithm` designs and fixes, `@algorithm-designer` judges.
