# Migration discipline: worked examples

For pack authors. This file is not installed in a project; nothing a halt needs lives here. The rules are in `ai-patterns/migration-guardrails.md`.

**A silent break.** V1's `getUser(missing)` returns `null`; V2's throws. A caller's `if (user)` now crashes. V2 returns `null`; throwing is a later change with an ADR and a plan for the callers.

**A gain nobody notices.** V1 selects 47 columns, its callers read four. V2 selects the four. The answer is the same, so it may ship in the port.

**One thing per PR.** "Port the orders report, add CSV export, a cache and paging" is four PRs: the port, then the cache with its numbers, then the export, then paging with an ADR.

**Speed that keeps the answer:** ten awaits in a row become a bounded parallel call; one query plus one per row becomes a join or a batch; a filter in code moves into the query; a lookup repeated in one request is kept for that request. Order, nulls and ids stay as V1 had them.

**A traffic plan:** shadow 7 days with at most 0.1% of answers different, 1%, 10%, 50% for a day each, then all; V1 stays alive for 14 quiet days.
