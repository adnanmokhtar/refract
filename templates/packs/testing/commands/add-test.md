---
description: Add tests for a target file or feature, mirroring the repo's test framework and style, and prove each one fails when the code breaks.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-test [target] [--review]

Tests for code that exists. Test first: `/tdd`. A bug: `/fix-bug` writes its own failing test. Throwaway code: none.

## 1. Read before writing

- [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md); the target whole (branches, errors, limits, dependencies);
  `ai/patterns/test-strategy.md`.
- **Is the subject already tested?** Search its name in the test tree. A new case joins that file. A new file only for a new subject or
  a different setup.
- **The mirror:** the closest test in the same module, else the same layer. Two disagree: the most recent and most used; name it. None:
  the project's best test of that kind. None at all: ask under `askPolicy` `technical: ask`; under `decide`, follow the runner's
  documented layout and list it in the report.
- **Expected values come from the spec or a worked example,** never from what the code returns today. The code looks wrong: that is
  `/fix-bug`, not a test that pins the fault.

## 2. Write

- **Copy the mirror** in: runner, file name and place, imports, nesting, fixture builder, where it fakes, clean-up, assertion style. Any
  difference needs its reason in the report, else change it back.
- **The lowest level that can prove it:** unit for logic, integration with a real database for persistence, end to end only for a user's
  path nothing else covers.
- **Cases:** the normal one, each typed error and refusal, each limit at its exact value, and where they apply: wrong role, no token,
  another tenant, the same event twice.
- **Assert the outcome,** not that a call happened. Fake at the edge the project owns; never the code under test.
- No fixed wait, real clock, unseeded value or real network. No `.only`, no `.skip`.
- `@test-engineer` may write them, given the target, the mirror and the cases.

## 3. Prove each file

Green means it ran. Do all three:

1. **Three runs in a row** give the same result, and the tests that were green still are.
2. **It fails when the code breaks.** With a mutation tool: `mutation-probe` on the target; add the assertion for each survivor on a
   branch your tests own. Without one: for each main branch, change one thing in the code (flip the comparison, return the wrong
   value, skip the guard), see the test go **red**, put the code back, see green. Still green while the code is broken: the
   assertion is wrong; tighten it. **Never leave a change behind:** `git diff` on the source must be empty.
3. **The edges are there:** each typed error and each limit. A pure function with a rule over all inputs: `property-invariants`.

A line no test runs is `coverage-gap`'s; coverage is a floor, not the proof.

## 4. Report

Per file, one of `mutation-killed` (the `path:line` changed, the change, the test that went red) or `effectiveness-unverified` (why
it could not be done). The verdict follows:

- **PRODUCTION-GRADE:** every file `mutation-killed`, stable, edges covered.
- **INCOMPLETE:** name each survivor with its missing assertion, each missing edge, each file that changed between runs.
- **UNVERIFIED:** name the files whose strength was not measured.

```
## /add-test: 2 files, 18 cases: INCOMPLETE
Mirror: <path>   Runner: <name>   Runs: 3/3 the same   Strength: 41/46 mutants (tool) | by hand, 2/2 files
create-order.spec  mutation-killed: create-order:88 'pending' → 'active' turned "creates a pending order" red, restored
order-repo.spec    mutation-killed: order-repo:31 tenant filter removed turned "hides tenant B's rows" red, restored
Missing: pricing:42 `>` → `>=` survived. Add: calc(limit) gives no discount.
```

`--review`: then dispatch `@test-reviewer` on the new files and print its findings; apply nothing. A test that fails now and then
goes to `/flaky-test-hunt`; never loosen it. One line in `ai/dynamic/changelog.md`. The same setup written three times: propose a shared builder
(`test-factories`).
