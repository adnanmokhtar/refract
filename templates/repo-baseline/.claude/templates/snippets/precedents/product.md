# Precedents: Product (half-built features, tracking, plans, launch, traceability)

The verifier opens this for a product candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Product. A match clears the candidate unless the **Flips** evidence is shown with a `file:line`, a config value or a run.
Numbers are stable. Flags are devops's; dead pages code-quality's; copy and routing frontend's; UI states ui-ux's; personal data and server enforcement security's; money business's.

## The claim, restated

Each names **both ends**, or the missing end after a written search:

- **Surface:** **[call, link, form, placeholder at file:line]** reaches **[no route / no page / fake rows / no effect]** on a surface that ships.
- **Analytics:** **[event at file:line]** sends **[name, keys]** at **[intent, before the await, after commit]**, while **[the plan]** says otherwise.
- **Plans:** **[source A]** and **[source B]** state different values, after every global guard and the central plan map were read.
- **Launch:** **[rule]** is FAIL or UNVERIFIED because **[the field, ledger line or tool exit]** reads **[value]**.
- **Traceability:** **[criterion id]** has no test, or a test cites an id no spec holds.

Refute the join first: was the global prefix resolved, is that file the plan, is that catalog the list?

## Surface

1. **Webhooks, callbacks, health, public APIs, mobile and cron** have no caller here. 2. **A proxied path is served.** Flips: only Vite's dev proxy serves it.
3. **An empty handler beside a real one** is meant. Flips: no sibling does anything. 4. **"Coming soon" out of reach** (comments, a flag off everywhere, stories). Flips: reachable with the flag on.
5. **Mocks in a demo build.** Flips: in the production bundle, or not gated. 6. **Pages reached from mail, ads, QR** have no in-app link.
7. **The project's own route-parity test decides:** run it, report what it misses. Flips: skipped in CI, or an allow-list entry with no reason. 8. **`/logout` and downloads** are API routes.
9. **More than half unserved and more than half uncalled** means the join is wrong: fix it, report nothing.

## Analytics

10. **Page views, `identify`, vendor events** are not plan events. 11. **A server leg may deliver what the pixel does not.** Flips: no leg does. 12. **Alike names may be two events.** Flips: same trigger, same keys.
13. **Hashed before the vendor** is no leak. Flips: raw data reaches a third party. 14. **`Started` and `Clicked` fire on intent;** `Purchased` before the confirmation, or on failure too, is the fault.
15. **An impression per open repeats.** Flips: more than once per open. 16. **No plan, no plan difference:** print N/A. 17. **A name built at run time** is unresolved, never a mismatch.

## Plans

18. **Two guards may each own one key family:** read all before "ungated". Flips: a key neither knows. 19. **The central plan map is the source;** a plan literal in a feature check outside it is the fault.
20. **Grandfathered and fair-use limits** differ on purpose. Flips: no record. 21. **Billing ids in seeds and tests** are fine. 22. **Marketing copy is read for numbers only.**

## Launch

23. **On-call, restores, drills** are UNVERIFIED from files. 24. **N/A stays in the table with its reason.** 25. **The bar follows the stage:** beta bronze, general release silver. 26. **Kill switches are permanent.**
27. **A template is not a record:** `TBD` or `<…>` is FAIL. 28. **Levels are gates, never a weighted sum.** 29. **A ledger row needs its report, fresh.** 30. **A tool that did not run is NOT-RUN.**

## Traceability

31. **An id in a title is a link, not proof:** read the assertion. 32. **`@wip` steps** look unused. 33. **"Fast (p95 under 300 ms)"** is bounded. 34. **`ears-lint.py` reads one format only.** 35. **A tracker id** resolves there. Flips: the prefix is the spec's own.

## Posting

36. **No user, dashboard or decision harmed** is Hardening. 37. **Every row carries both ends, or its rule id and evidence.** 38. **One wrapper is one finding.**

## Do not dismiss with

"Every mocked test passes" (a mock serves the route nobody serves) · "the event was added" (did it arrive?) · "there is a runbook" (open it) · "the checklist is green" (which rules ran?).
