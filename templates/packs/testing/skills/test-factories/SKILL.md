---
name: test-factories
description: Use when the same test object is written out in three or more tests, when tests pass only in one order because they share a fixture, or when one new required field breaks many test files. Moves test data into factories with defaults and per-test overrides. Changes setup only, never an assertion.
kind: skill
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# test-factories

A test asks for a `User` and names only the field it is about. This skill builds the data; what a collaborator answers is a test double (`ai/patterns/test-doubles.md`).

## Find

Read the tests and their support files. Four faults, each with its `path:line`:

- **Copied literal:** the same object written in 3 or more tests, with one or two fields that differ. Give the count and the fields that vary.
- **Shared fixture that tests change:** a module-level or `beforeAll` object one test writes and another reads. **Prove it:** the test passes in the suite and fails alone or in another order. A shared
  object nobody changes is fine.
- **No way to override:** a factory that always gives the same object.
- **Fixed unique value:** a constant email, slug or external id. Two of them collide.

## Fix

1. **Use the library the repo has**, else the stack's usual one, and say so: FactoryBot (Ruby), Fishery (JS, TS), factory_boy (Python), Instancio (Java, Kotlin), Laravel factories (PHP), Bogus or AutoFixture (.NET). In Go
   write a builder by hand; that is the custom. Never add a dependency silently.
2. Default every field to a valid, dull value. A test sets only what it is about: `orderFactory.build({ status: 'paid' })`.
3. Number the unique fields: `user-${n}@example.test`.
4. Build what the object needs (an order builds its customer), unless the test passes one in. Do not build a deep tree nobody reads.
5. In memory (`build`) unless the test needs the row (`create`).
6. Seed random values, and fix every field a test asserts.
7. Rows nobody changes (currencies, roles) are seeded once. Anything a test changes is built new.
8. A new required column gets its default in the factory in the same change; else unit tests pass on an object the database refuses.
9. A named variant only when several tests use it; otherwise an override.

Move the tests over, delete the shared fixture, then run the files **alone and in another order**. The assertions must be the same as before.

## Output

```
Test data: 22 files read, 1 copied literal, 1 shared fixture
COPIED LITERAL  test/order.spec.ts:20-32 (+5 more)
  The same 11-field Order in 6 tests; only `status` differs. Fix: orderFactory.build({ status }).
SHARED FIXTURE  test/support/fixtures.ts:8 sharedUser
  user-profile.spec.ts:44 sets role = 'admin'; permissions.spec.ts passes only after it. Alone: FAIL.
  Fix: userFactory in each test; delete sharedUser.
```
