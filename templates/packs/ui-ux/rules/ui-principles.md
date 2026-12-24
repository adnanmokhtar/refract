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
name: ui-principles
description: Usability and accessibility floor
kind: rule
pack: ui-ux
severity: must
applies-to: ui-ux-track
---

# UI principles

## Must

- Every control works by keyboard, in visual order, with a visible `:focus-visible` ring.
- Every input has a `<label>`; a placeholder is not one. Every `<img>` has `alt`, empty when decorative.
- Contrast ≥ 4.5:1 for text, ≥ 3:1 for large text and controls. Targets at least 24×24 px (AA), designed to 44×44.
- Loading, success, error and empty states on every async surface. Empty states explain what goes here AND offer one primary action.
- Buttons name the act, not "OK". Errors name field, rule and fix.
- A destructive action takes a typed confirmation or a 5-second undo.

## Must not

- Critical info on hover only, status by color alone, text cut with no way to read it.
- Icon-only buttons without `aria-label`. Disabled buttons without the reason.
- Stacked modals. Auto-focus below the fold.

## Should

- One primary action per screen. Validate on blur. Edit one field in place.
- Search, sort, filter and pages on a list past 50 items.

## Axis catalog

16 axes, 19 closure verbs, closed: `tokens` `wrappers` `patterns` `hierarchy` `type-scale` `rhythm` `density` `states` `contrast` `focus` `iconography` `motion` `tap-target` `cta` `affordance` `surface`. Never a 17th: another finding goes to `architectural-diagnosis`, `refactoring-sweep` or the person. For a sweep: `ai/patterns/axis-catalog.md`.

Lint setup: `.claude/templates/snippets/ui-principles-full.md`.
