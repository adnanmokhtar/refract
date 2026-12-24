# Precedents: Testing (tests that cannot fail, never run, flake, or lie)

The verifier opens this for a testing candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Here the tests **are** the code under
review. Proofs: [`proof-oracles.md`](../proof-oracles.md) § Testing. A match makes the candidate **Hardening**; the **Flips** evidence brings it back.
Numbers are stable.

## The claim, restated

- **Strength:** if **[this edit at file:line]** shipped, **[the tests that run that line]** would still pass, because **[nothing asserts it / it asserts the mock / it is
  never awaited or collected / CI masks it]**, and **[a behaviour callers rely on]** would break unseen.
- **Determinism:** test T fails **k of N** runs under **[seed, TZ, date, workers, order, offline]** because of **[the source at file:line]**.

The unit is a behaviour: a weak test is no finding when another test pins the same thing. Search every layer (unit, e2e, contract, types) by name and by assertion.
First: is the test collected, and does a CI job run it? Judge in CI's environment, not the laptop's.

## Versions

1. **Vitest 5 fails an un-awaited `.resolves`.** Flips: 4 or older, where it is silent. 2. **Jest 30 can pass one with exit 0** beside another file or with `--forceExit`.
3. **pytest 8.4 fails an async test no plugin runs.** `assert coro()` still passes. 4. **pytest skips a `Test*` class with `__init__`** with only a warning; a loose `xfail` that passes exits 0.
5. **Python 3.12 rejects mock assertion typos;** `m.assert_called_once` with no `()` stays silent. 6. **PHPUnit exits 0 on an assertion-free test** without `--fail-on-risky`.
7. **Retry plugins pass a flake as green** unless the flaky gate is on (Surefire, Gradle, nextest, Playwright). 8. **Vitest 5 clears mock calls by default;** clearing is not restoring.
9. **Lint presets only warn** (`expect-expect`, `no-exclusive-tests`). 10. **Go 1.22 loop variables;** 1.24 vets test names. 11. **Playwright's healer can add a skip.** 12. **`CI=true` changes runner defaults:** read the config the job gets.

## Assertion strength

13. **A guard before a value assertion** is fine. 14. **Existence can be the behaviour:** `getByText` throws when absent. Flips: the name promises a value or order.
15. **`toBeNull()`, `toEqual([])`** are exact; only the negated forms are weak. 16. **A status is an oracle for a refusal.** Flips: a 2xx alone on a list whose body matters.
17. **`not.toThrow`** beside a rejection test is fine; a smoke test as the only test is Medium. 18. **Round trips and independent references** are not tautologies.
19. **A loop over a literal table** cannot be empty. 20. **A call is the outcome** when send or publish is the contract and the arguments are pinned. Flips: only a count.
21. **A pass-through adapter may echo the mock.** Flips: it transforms. 22. **Small reviewed snapshots** are fine. Flips: rewritten with the behaviour, or the only check of new logic.
23. **pytest `assert`** is real. 24. **Property, contract and type tests, strict mocks, asserting helpers** count: read the helper.

## Execution

25. **A skip with a reason, link and condition** is fine. Flips: always true in CI. 26. **A gated suite** runs when the job provides the capability: read the job.
27. **Fuzz, load or long e2e outside the PR gate** is fine with a scheduled run and an owner. Flips: no workflow names it. 28. **`continue-on-error` on an advisory job** is fine, never on required tests.
29. **Retries** need a scope, a flaky report, an owner, at most 2. 30. **`--forceExit`** with a reason. Flips: any un-awaited assertion there. 31. **Reasoned coverage exclusions;** no floor at all is Pre-existing.
32. **Base classes and helpers** are not tests. 33. **Declared order** is meant.

## Determinism, doubles, coverage

34. **Sleep under a fake clock** is fine. 35. **Clock reads for durations** are fine. 36. **Seeded randomness** is fine; pytest-randomly hides an unseeded Faker, so vary the seed. 37. **Shared immutable fixtures** are fine.
38. **Real network in a tagged e2e suite** is fine. 39. **Mocking collaborators is the point;** mocking the code under test is the fault. 40. **Testcontainers is the real engine** on production's major version; PGlite lacks locking; SQLite only when production is.
41. **Equivalent mutants** leave the count with a reason. A lane's exit code is not its verdict (gremlins exits 0 under its threshold); `npx stryker` with no local core runs a dead package.
42. **A race the test exposes is a product bug,** never fixed by a wait. 43. **Style smells** are never findings. 44. **Jest gives each file its own `process.env`.** Flips: another runner, or a write inside one case.
45. **A sweep over all registered routes** covers routes nobody names. Flips: it excludes the route, checks only "no 5xx", or reads only guard metadata when the question is the refusal or the tenant.
46. **A fixed future date** is data when nothing compares it to the clock. Flips: an integration test.

## Do not dismiss with

"Coverage is 100%" (run is not checked) · "it only flakes 1%" · "the retry handles it" · "the e2e covers it" (name it and its assertion) · "it fails when I run the file alone" (§ 2) · "the job is
green" (read the log under a masked exit).
