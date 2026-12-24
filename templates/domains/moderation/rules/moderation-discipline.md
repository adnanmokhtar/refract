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
name: moderation-discipline
description: Content moderation & trust-safety discipline
kind: rule
---

# Content moderation and trust and safety

> **Hard rule.** Nothing a user posts reaches other users before it is scanned, and an edit is scanned again. Known illegal content is kept as evidence, blocked and reported, never just deleted. Every action has a named actor, a reason and a way to appeal. The reported person never learns who reported them.

Which content must be reported, to whom and how long it is kept is law, and differs by country: get it in writing from counsel. In the US, apparent child sexual abuse material goes to NCMEC and is preserved for a year. Scanning private messages has its own limits, in the EU above all.

## Must

- **Let the verdict decide who sees it.** Until then only the author does: feed, search, notifications, previews and the direct media URL included.
- **Run both a classifier and a match against known-illegal hashes on media.** A "safe" score never overrides a match.
- **Give a match, or a high-confidence child-abuse score without one, its own path**: block, lock the account, store evidence write-once with narrow access, report, audit. It never enters the normal review queue, and the user is told nothing that reveals the report.
- **Send the uncertain band to people**, with a deadline. No permanent ban by score alone.
- **When the scanner fails, hold the content.** An outage must not become an open door.
- **Scan again on every edit, and apply a verdict only to the version it judged.** A verdict that arrives after an edit belongs to the old text.
- **Record actor or rule version, reason and evidence in the same transaction as the action.** An unexplained ban cannot be defended.
- **Offer an appeal for every action, automatic ones too, decided by someone else.** A reversal restores the content and is recorded.
- **Limit reports per reporter, count one per reporter and target, and let a high count ask for review, never remove.** Otherwise a group can take anyone down.
- **Build the target's view from a list of allowed fields**, without reporter id, name, free text or exact time: the wording alone can give the reporter away.
- **Limit moderators to their area, under personal accounts.** Log what they look at, not only what they do.

## Must not

- Copy illegal material into logs, tickets, chat, test data or an AI tool.
- Reveal a shadow ban through counts, errors, response shape or a second account's view.
- Let the media of removed content live on at the CDN.
- Let the original moderator decide the appeal.

## Should

- Store policy, model and hash-list versions with each verdict; match old media again when the list grows.
- Blur and mute by default in review tools, and limit time on the worst queues.
- Alert on matches, scanner errors, queue age and report bursts on one target.

Example: `ai/patterns/moderation-pipeline.md`. Check: `/audit-moderation`.
