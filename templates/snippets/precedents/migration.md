# Precedents: Migration (V1 to V2: is the difference real, live and undeclared?)

The verifier opens this for a migration candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Migration. A match clears the candidate unless the **Flips** evidence is shown with a V1 **and** a V2 `file:line`, a ledger or `pair-map` row, or a run.
Numbers are stable. A fault that exists whatever V1 did belongs to its own pack; migration reports the difference.

## The claim, restated

> On **[route, verb, job or money path]**, V1 at **[pinned commit, file:line]** does **[behaviour]**, and V2 at **[file:line, or none after the search in § 1]** does **[another]**, with no ADR and `changes_baseline` for it.

Refute the pair first: is the V1 side live, is this its counterpart, did the lane calibrate? A behaviour needs a run on both sides; a dropped route, guard, observer, constraint or schedule needs both ends cited. Versions come from both lockfiles.

## Scope

1. **No counterpart is a candidate until searched:** middleware, base classes, global guards, gateway, triggers, infra, sibling services. 2. **Dead V1 is no drop.** Flips: a caller in code, tests, cron, routes, infra or logs.
3. **A declared break** (ADR and `changes_baseline`) is no drift. "We fixed a V1 bug" needs the same. 4. **One-codebase correctness** is its owner's. 5. **Reading never proves equivalence.** 6. **No lockfile:** unread, not assumed.

## Order, nulls, money, data

7. **Order drift** counts when something depends on it. Flips: a consumer shows the list as delivered. 8. **`null`, absent, `[]`** differ when a consumer is typed or branches. 9. **Message text is free;** status, code and field keys are not.
10. **Times and ids are noise** only if two V1 runs differ too. 11. **Any rounding difference on a stored, charged or reported amount is high.** Display only: Hardening. Flips: the display is what is charged.
12. **Append-only data needs no dual write,** but needs counts. 13. **Declared lag is no drift.** 14. **Sampling states its rate** and scans the newest rows whole. 15. **A reconciler that trims, uppercases or skips proves nothing about that class.**
16. **A loader's default casts are findings** on columns they touch (pgloader: zero dates to NULL, `tinyint(1)` to boolean).

## Cutover and agents

17. **Shadowing a write route without isolating effects** is a blocker, even at 1%. 18. **The point of no return is a named, signed step;** V1 is not dropped in the release that flips writes. 19. **A session difference** counts only on routes both halves serve.
20. **A port that edits, skips or re-records V1's tests** proves nothing.

## The inventory engine

21. **With no V1 tree there is no GO.** Lost guards, scopes, constraints and trims can still be found; drops stay Unconfirmed. 22. **A lane that differs on a known-equal pair** is blocked. 23. **Over half unmatched on both sides** is a prefix fault: fix the join.
24. **An inventory is fresh only at its pin.** 25. **A skipped V1 suite is NOT-RUN.** 26. **A `pair-map` row needs a reason.** 27. **One global wiring gap is one finding.** Write, guard and money rows are never closed in bulk by name. 28. **A counterpart outside the app counts once read.** Flips: it covers fewer routes, roles or schedules.

## Laravel to NestJS

29. **Laravel trims and nulls every string; Nest does not.** Clear only with a global transform. 30. **Nest routes are open unless a guard runs.** Read `APP_GUARD`, `@Public()`, policies, constructors.
31. **422 with fields becomes 400 with a list.** Clear when declared and every client moved. 32. **Observers and traits act with no call in sight.** Clear when V2 emits the same set.
33. **PHP rounds -2.5 to -3, JS to -2;** PHP 8.4 also changed `round(0.285, 2)`. Clear with one decimal library and a named mode.

## Engines

34. **Postgres returns unordered rows in any order.** 35. **A `_ci` unique key becomes case-sensitive.** Control: `citext` or `lower()`. 36. **REPEATABLE READ becomes READ COMMITTED:** read-then-write needs a lock.
37. **PHP JSON:** `[]` for empty, an unset array becomes an object, `12.0` prints `12`. 38. **Laravel's `one|many` is not Arabic's six plurals.**

## Supabase to NestJS

39. **The prefix halt is the port's shape:** join route by route. 40. **`verify_jwt` is not authentication;** the public key passes it. 41. **RLS with no V2 filter** is a candidate until V2's queries are read. Flips: a read with no tenant.
42. **A `SECURITY DEFINER` function skips RLS:** its body is the whole guard. 43. **A V1 CHECK with no V2 row:** read the migration and the DTO. Flips: neither holds the bound.
44. **Mapped routes are checked, the rest is unreviewed.** 45. **Forced RLS in V2 is a scope;** unforced under the table owner is not. 46. **A guard that reads metadata guards only routes that carry it.** Flips: it denies without it.
47. **An outbox event carries its consumers' effects.** Flips: the consumer filters it, or none lists it. 48. **A V1 job whose target is gone** was already dead. Flips: a run succeeded. 49. **Rounding pages or batches** is not money. Flips: the line names an amount.

## Do not dismiss with

"It compiles" · "the tests pass" (which, against what?) · "same code in TypeScript" (`round`, `substr`, `json_encode` differ) · "0 mismatches" (what does it ignore?) · "we will reconcile after cutover" · "1,200 V1-only routes" (§ 23).
