---
purpose: The domain spec a new-project prompt carries, section by section. Opened by commands/refine-prompt.md for that one class, and read back by commands/scaffold-project.md by section number and name.
---

# The new-project spec

Saved to `ai/ideas/<YYYYMMDD>-<slug>.md`. It replaces the core of [`commands/refine-prompt.md`](../../commands/refine-prompt.md) § 3: keep the title and
the `Task class` line, then these 17 sections, numbers included. `/scaffold-project` reads 5, 6, 12, 13 and 17 by number. A section
you cannot fill says who can, never an invented answer.

| # | Section | What it holds |
|---|---|---|
| 1 | Pitch | One sentence: who, what, why it is better than today |
| 2 | Problem | What people do now, what it costs them, how you know |
| 3 | Personas | Two to four, each with what they do all day and the device they hold |
| 4 | Jobs to be done | "When … I want … so that …"; every persona has at least one |
| 5 | MVP scope IN | Features in build order, each tied to a job |
| 6 | MVP scope OUT | What waits, and why |
| 7 | Inspirations | Products to learn from, and exactly what to take from each |
| 8 | Data model | Main entities, who owns each, what must be unique, what is kept for how long |
| 9 | User flows | Each job from its entry to its end, with the failure path |
| 10 | Permissions | Every role and what it may see and do; one customer's data kept from another's |
| 11 | Non-functional | Speed, uptime, languages and scripts, accessibility, offline, privacy law |
| 12 | Scale and budget | Users and records on day one and in a year; what may be spent a month |
| 13 | Look and brand | Name, mood, what it must not look like; whether people judge it by its look |
| 14 | Risks | At least three, each with what reduces it |
| 15 | Assumptions | What would change the plan if it were false |
| 16 | Success metrics | The number that says it works, and by when |
| 17 | Decisions deferred to /scaffold-project | Stack, hosting, architecture; **hard limits here** ("must use Postgres", "no Vercel") |

**Where to go deeper**
- For consumers: the first minute, coming back, sharing, the look (3, 9, 13).
- For businesses: roles, approval, audit trail, import of today's data, invoices (8, 10, 11).
- Marketplace: both sides, who pays whom and when, refunds, disputes, trust (8, 9, 10).
- Live or collaborative: who sees what change, conflicts, a lost connection (8, 9, 11).

**Check before you save:** every feature in 5 serves a job in 4; every flow in 9 has its entities in 8 and its role in 10; nothing in 6 is needed by 5; 17
does not contradict 12.
