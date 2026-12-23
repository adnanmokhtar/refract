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
name: workflow-discipline
description: Workflow / state-machine discipline
kind: rule
---

# Workflow and state machine

> **Hard rule.** The allowed moves are written in one table, and one function makes them. It checks that the move is allowed from the state the row has **now**, writes state, history and outgoing messages in one transaction, and does nothing the second time.

For orders, approvals, tickets, onboarding and the like inside one service. Long processes run by an engine such as Temporal follow that engine's rules.

## Must

- **Declare states as a closed list, and moves as (state, event) → state.** What is not in the table is refused.
- **Change state only through the one function.** `status = 'shipped'` in a controller, script, import or bulk update skips the check, the history and the messages.
- **Guard against two at once**: `UPDATE … WHERE id = ? AND status = ?` and look at the number of rows, or lock the row first. Read, check, then save lets two approvals through.
- **Recognise a repeat first, by its own id**, before asking whether the move is allowed. The row may have moved on since, and a repeat must not become an error.
- **Check conditions inside the transaction**, on fresh data: paid, in stock, permitted.
- **Say who may make each move.** Allowed for the order is not allowed for this person.
- **Write messages and calls to an outbox in the same transaction.** Sent before the commit, the mail goes out for a move that failed; after it, a crash loses it.
- **Do not say "paid" before the money has moved.** Ask, wait in a named state, move on when the answer comes. Both answers and silence have a way out.
- **Write one history row per move**: from, to, event, who, why, when.
- **Give every waiting state a time limit and an owner**, counted from when it was entered, not from the last edit.
- **For steps across services, save each step as it is done**, with how to undo it. If undoing fails, stop in a state a person sees. Never mark it cleanly cancelled.
- **When you add, rename or remove a state**, find everyone who reads it: rows in the middle, filters, reports, screens, other services.

## Must not

- Keep state in several yes/no columns that can contradict.
- Force two lives into one status. Payment and delivery move separately: give each its own.
- Leave a state with no way in or no way out, unless it is an end.
- Fix data with a plain update. Add an "admin correction" move with a reason.

## Should

- Name events by what happened (`payment_received`).
- Offer the screen the moves this person can make now, from the same table.
- Draw the picture from the table.
- Put a database check on the column's values.

Example: `ai/patterns/state-machine.md`. Check: `/audit-state-machine`.
