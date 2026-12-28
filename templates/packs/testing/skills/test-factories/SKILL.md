---
name: test-factories
description: "Moves test data into factories with defaults and per-test overrides. For the same object written in three tests, tests that pass only in one order because they share a fixture, or one new field that breaks many tests. Never changes an assertion."
kind: skill
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# test-factories

A test asks for a `User` and names only the field it is about. What a collaborator answers is a test double (`ai/patterns/test-doubles.md`), not this.

## Find

Four faults, each with its `path:line`:

- **Copied literal** in 3 or more tests: give the count and the fields that vary.
- **Shared fixture that tests change:** one test writes it, another reads it. **Prove it:** the test passes in the suite and fails alone or in another order. A shared object nobody changes is fine.
- **A factory with no override.**
- **Fixed unique value:** a constant email, slug or external id; two of them collide.

## Fix

- **The library the repo has**, else propose the stack's usual one and never add it silently: FactoryBot, Fishery (JS, TS), factory_boy, Instancio (Java, Kotlin), Laravel factories, Bogus or AutoFixture. In Go a builder by hand is the custom.
- Every field defaults to a valid, dull value; unique ones are numbered (`user-${n}@example.test`); random ones are seeded, and any field a test asserts is fixed.
- Build what the object needs, unless the test passes one in; no deep tree nobody reads. In memory (`build`) unless the test needs the row (`create`).
- Rows nobody changes (currencies, roles) are seeded once. Anything a test changes is built new.
- A new required column gets its default here in the same change; else unit tests pass on an object the database refuses.

Move the tests over, delete the shared fixture, then run the files **alone and in another order**. The assertions are the same as before.

## Output

```
Test data: 22 files read, 1 copied literal, 1 shared fixture
COPIED LITERAL  test/order.spec.ts:20-32 (+5 more)
  The same 11-field Order in 6 tests; only `status` differs. Fix: orderFactory.build({ status }).
SHARED FIXTURE  test/support/fixtures.ts:8 sharedUser
  user-profile.spec.ts:44 sets role = 'admin'; permissions.spec.ts passes only after it. Alone: FAIL.
  Fix: userFactory in each test; delete sharedUser.
```
