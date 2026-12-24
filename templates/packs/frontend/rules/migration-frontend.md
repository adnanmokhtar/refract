---
paths:
  - "**/migrations/**"
  - "**/migrate/**"
  - "**/alembic/versions/**"
  - "**/prisma/migrations/**"
  - "**/db/migrate/**"
  - "ai/migration/**"
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
paths-origin: pack-default-464c2c64
name: migration-frontend
description: "Porting a UI: every click path of the old app must still exist"
kind: rule
pack: frontend
severity: must (when a migration layout is detected)
applies-to: frontend-track, v1-to-v2-ports
extends: migration/rules/migration-discipline.md
---

# Migration rules for the front end

**The path a user takes to a feature is part of what V1 shipped.** A component that exists in V2 and cannot be reached is lost, and file diffs and counts still say PARITY. The rest is in `migration-discipline.md`, `frontend-principles.md`, `i18n.md`.

## Stack-aware primitive set (frontend)

`validate-migration-artifacts.sh` counts these on both sides: `route_def` `tabs` `input_html` `form_total` `dropdown` `button` `click_handler` `conditional_render` `permission_gate`. V2 under 70% of V1 on one fails a PARITY verdict. The project's own wrappers are in `_extracted-idioms.md`.

## Frontend audit axes

**Navigation inventory (Section 0, two layers, before anything else).**
- **Layer A:** every route from every router file, V1 and V2.
- **Layer B:** open **each** page and look inside for tabs, `role="tab"`, menu arrays, inner outlets, accordions. A route with 14 tabs in its own template is 14 places. Without Layer B the audit HALTS.
- Each V1 place has a V2 place, or is DRIFT with a closure verb. Each extra V2 place gets a decision. A V1 component no reachable place shows is dead: do not port it.

Then, each with a table once the V1 file passes the count:

| Axis | Table from | Row |
|---|---|---|
| Form fields | 5 inputs | name, type, checks, default, disabled and hidden when; V1 line and V2 line |
| UI affordances | 3 buttons, menus, dialogs, toggles | permission, handler, effect |
| Event handlers | 3 | the function called on each side |
| Per-button permission gates | 1 | the condition word for word; a difference is P0 or P1 |

Also: every query parameter V1 sends, read line by line; keyboard, names and focus against an axe baseline; same meaning in the markup; fetch again on return, on language change and on tenant change.

## Frontend anti-patterns

- **The Buried Tab:** a V1 tab became a section to scroll to. Make it a place again.
- **The Fragmented Tab**, **The Consolidated Page:** one tab became several routes, or a page became a tab. Back to V1's shape, or an ADR with `user_decision_quote`.
- **The Layer-A-Only Scan:** routes read, pages not opened.
- **The Zombie Tab Component:** ported although nothing in V1 reached it.
- **The Two-Locale Submit Shape:** keep V1's wire shape, build it from the language list.

## Frontend Transposition Trap fingerprints

Right in V1, wrong here: a raw element where the project has a wrapper; a label translated twice; a column around a field that has its own; a second signed-in HTTP client or a hand-made `Authorization` header; session read from storage; V1's grid copied; a fetch only on mount on a page the router keeps; fixed language keys.

## Phase 3 (Retrieve): frontend specifics

Read the model page of the kind you port (`_extracted-codebase.md § Gold standards`): list, detail, form, hook, service. A dialog: two of them. A service: its own and the base. Write `mapping/<feature>.md`.
