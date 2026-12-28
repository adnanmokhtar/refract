---
name: test-strategy
description: "Pattern: Test Strategy"
kind: ai-pattern
pack: testing
---

# Pattern: Test Strategy

> **Hard rule:** prove each behaviour once, at the lowest level that can prove it. A flaky test is a bug: fix it or remove it, never retry it.

For code that will be kept. A throwaway script needs one normal-case test at most; a spike with an end date needs none.

## Which level

| Level | Time for one test | Proves |
|---|---|---|
| Unit | under 100 ms, no I/O | rules, branches, limits, mapping |
| Integration | under 1 s | queries, constraints, transactions, middleware, on the production engine |
| End to end | under 30 s | that the parts are wired: sign in, the main path, payment |

- A level over its time is holding the wrong test, not a slow one.
- There is no right ratio: rich rules give many unit tests, code that moves data between services more integration tests. The shape to refuse is mostly end to end. A level that catches nothing the one below cannot: trim it.
- "Covered by the end-to-end suite" needs the test's `path:line`.

## What to test

Every branch of a business rule, each typed error, each limit (the maximum, midnight, a clock change, another locale); every fixed bug, test first; every endpoint with a good user, no user and another tenant's user; every webhook twice. Not: the framework, getters, private methods, the same behaviour at a second level.

**Any code that reads or writes tenant data ships this test:**

```ts
it("does not return tenant B's orders to tenant A", async () => {
  await asTenant('A', () => orders.save(anOrder()));
  await asTenant('B', () => orders.save(anOrder()));

  const seen = await asTenant('A', () => orders.findAll());

  expect(seen.map((o) => o.tenantId)).toEqual(['A']);
});
```

## Keep it honest

- **Coverage** shows what never ran: the gate is today's number and only rises. Whether a test is strong: `mutation-probe`, on the change and the critical modules, not the whole repo on every change.
- **CI:** unit and integration on every change, end to end on the main branch and nightly; a red run blocks. A skip has an owner, a reason and a date (`THR-TODO`).
- **A flake** goes to `/flaky-test-hunt` the day it is seen. Set aside, it is listed with its owner and date, and comes back only with its cause fixed.
- **Snapshots** only where the shape is the promise, and small.
- **A test file far longer than its source** usually means the source does too much.
- **After a clean-up, hold the size:** a test that fails when the number of test files passes a recorded limit, raised only with a reason.

## Starting from nothing

1. Get the build green: fix or remove red tests. Report coverage, with no gate yet.
2. Unit tests on the module that changed most this quarter; then the ratchet.
3. One end-to-end test of the main path, nightly; one integration test on the module with the most queries, on the real engine.
4. Fix flakes as they come. Widen from there.

How a test is written: `.claude/lenses/test-craft.md`. Fakes and mocks: `test-doubles.md`.
