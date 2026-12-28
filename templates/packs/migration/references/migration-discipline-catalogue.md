# Migration discipline: worked examples

For pack authors; not installed in a project. The rules are in `ai/patterns/migration-guardrails.md`.

**A silent break.** V1's `getUser(missing)` returns `null`; V2's throws. A caller's `if (user)` now crashes. V2 returns `null`; throwing is a later change with an ADR and a plan for the callers.

**A gain nobody notices.** V1 selects 47 columns, its callers read four. V2 selects the four. The answer is the same, so it may ship in the port.

**One thing per PR.** "Port the orders report, add CSV export, a cache and paging" is four PRs: the port, the cache with its numbers, the export, then paging with an ADR.
