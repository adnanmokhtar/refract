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
name: job-design
description: Job design rules
kind: rule
---

# Background jobs

> **Hard rule.** A job will run twice, run late, or run after its record is gone. Running it again changes nothing more. It gives up after a set number of tries and lands where someone looks. Its payload holds ids, never secrets.

## Must

- **Make the second run harmless**: check the record's state, write with `ON CONFLICT` or a conditional update, and give every outside call (charge, email, API) a key made from the business act, the same on every try.
- **Queue only what is committed**: an outbox row in the same transaction. A hook after commit is weaker: a crash between the two loses the job. `save()` then `queue.add()` sends jobs for orders that do not exist.
- **Set tries, backoff and a time limit** on every queue, by `THR-RES-RETRY`. Read your library's default first: some never retry, some retry for ever.
- **Retry what can heal** (network, 429, 5xx, lock). Bad data and 4xx stop at once.
- **Keep what gave up** with its payload and error, alert on it, and have a way to run it again.
- **Carry ids and the tenant**; load the record fresh and set the tenant context before the first query. A record that is gone is a quiet end, not an error.
- **Cut long work**: many small jobs, or batches with a saved position and a short transaction each. A lock or visibility time shorter than the work runs it twice.
- **Share fairly**: one tenant's import must not hold every worker. Separate queues for long and short work, a cap per tenant.
- **Finish on shutdown**: take no new job, let the running one end or hand it back.
- **Fit workers to the database pool**: concurrency × processes × connections per job.
- **Log and measure**: job id, tenant, try, time, outcome; waiting count, age of the oldest, failures.

## Must not

- Catch the error and return: the job is marked done and the work is lost.
- Put passwords, tokens, card or personal data in a payload: everyone who can open the queue reads it.
- Put the try number in the idempotency key: every retry is then a new charge.
- Change a payload's shape while old jobs wait. Accept both shapes for one release.
- Leave a user waiting on a job with nothing to look at: answer 202 with a status they can follow.

Shape: `ai/patterns/queue-producer-consumer.md`. Look: `/inspect-queue`.
