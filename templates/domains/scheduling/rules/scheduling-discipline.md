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
name: scheduling-discipline
description: Scheduling, availability & recurrence discipline
kind: rule
---

# Scheduling, availability and recurrence

> **Hard rule.** A future appointment is a local time in a named zone (`Africa/Cairo`), with the UTC instant worked out from it. The database, not a check in code, stops two bookings of one slot. Repeating events come from a recurrence library, always within a bounded window.

## Must

- **Keep local time and IANA zone for anything in the future**, and derive the UTC instant for sorting and conflicts. Governments change clock rules at short notice: with only UTC saved, "09:00" becomes 08:00. Work the instants out again when the zone data is updated. For what already happened, UTC is enough.
- **Keep all-day things as dates.** Midnight in a zone becomes yesterday somewhere else.
- **Let a constraint refuse the overlap**: an exclusion constraint on resource and range (Postgres), else a lock on the resource row and then the check. "If free, insert" books two people at once.
- **Put buffers and unexpired holds inside that same guard.** Otherwise payment ends with a slot already taken.
- **Use half-open ranges**: start included, end not. 10:00 to 10:30 and 10:30 to 11:00 do not collide.
- **Expand repeats with an RFC 5545 library in the event's local time**, then convert each one. Adding seven days to an instant drifts by an hour when clocks change.
- **Bound every expansion** by window and count. "Daily, for ever" is a valid rule.
- **Decide the two clock-change cases**: the hour that does not exist, and the one that comes twice. Libraries pick silently.
- **Check on the server**: in the future by the server's clock, inside working hours, not blacked out, right duration, a resource of this tenant.
- **Make booking safe to repeat**, by a key per caller; give each generated slot a unique key.
- **Work out "today" and working hours in the resource's zone**, and show times in the viewer's zone with its name.
- **Move an appointment in one step.** Cancel then book can lose both.
- **Before a reminder goes out, look again**: is the booking still there, at that time?

## Must not

- Save a local time without a zone, `EST`, or `+02:00` as if it were a zone.
- Read `new Date('2026-03-08 09:00')` on a server: it uses that machine's zone.
- Trust a slot list shown a minute ago.
- Split a series into unrelated events to change one day: keep exceptions.

## Should

- Store the rule, start, zone and exceptions; expand when asked.
- Ask the product owner what "monthly on the 31st" means in short months: the standard skips them.
- For classes with several places, count under a lock on the class.
- Tell people when a change moves their time.

Example: `ai/patterns/scheduling-availability.md`. Check: `/audit-scheduling`.
