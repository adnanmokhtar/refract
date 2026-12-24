---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
paths-origin: pack-default-407ed4eb
name: render-discipline
description: Render Discipline (rebuild / re-render waste)
kind: rule
pack: mobile
severity: must
applies-to: mobile-track, every-code-writing-task-in-mobile
---

# Render Discipline (rebuild / re-render waste)

> **Hard rule.** Drawing code MUST be pure and cheap: no request, no change of state, no navigation inside it. State lives in the smallest part that shows it. Lists that grow are virtualized. A fix ships with a count or a frame time before and after.

## The 8 detectors

| # | Detector | Sign | Fix |
|---|---|---|---|
| 1 | **oversized-state-scope** | state at the screen's root, shown by one leaf | `scope-state-down` |
| 2 | **side-effect-in-build** | a request, change or navigation while drawing | `move-to-lifecycle` |
| 3 | **missing-stable-subtree** | a fixed part drawn again | `extract-const-subtree` |
| 4 | **unstable-list-item-props** | a new closure or object per row | `memoize` |
| 5 | **unvirtualized-list** | every row built at once | `virtualize-list` |
| 6 | **animation-rebuilds-subtree** | each tick redraws the tree | `scope-animation` |
| 7 | **store-overinvalidation** | the whole store read for one field | `select-store-slice` |
| 8 | **logic-in-view** | rules, parsing or error mapping in the view | route to `/align`: move it to the state layer |

How each looks in this stack, its lint and its profiler: `.claude/references/<framework>.md` § Render-discipline fingerprints. Name the detector by number and name.

## Must not

- Memoize everything: waste the profiler did not show is a finding of its own.
- Hide a wrong state model behind a memo.
- Change what the user sees. A missing error state is another fix.
- Call it smooth because the best phone is.
