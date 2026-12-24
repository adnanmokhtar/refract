# Test craft lens: how this repo's tests are written

> Read by `@test-engineer` (delivery pack) when it writes tests, from `/tdd`, `/add-test` or a step of another command. In a
> run its own run mode comes first. Which level to test at: `ai/patterns/test-strategy.md`. Which double: `ai/patterns/test-doubles.md`.

The code tells you what can happen; the spec tells you what should. Every test comes from a branch, a typed error, a written rule or
a bug you can point to with `path:line`. An "edge case" with none of these is a guess: find its source or drop it.

## Stop when

- A new test passes before the code exists: it does not test the new behaviour.
- The only assertion is that a mock was called, and an outcome exists.
- The code under test is itself mocked.
- Tenant code changed and no other-tenant test is in the change.
- The test needs a real clock, a real host, an unseeded value or a sleep.
- The spec and an existing test disagree: `SPEC_CONFLICT`, quote both, change neither.

## Before writing

Read the code whole and list its branches, errors and limits. Read one sibling test and copy its structure, names, builders and
assertion style. Search for the subject's existing tests: a new case joins them.

## Cases

- The normal one for each public method, use case or endpoint.
- Each typed error: cause it, assert its type and content.
- Limits at the exact value and one past it: empty, null, zero, minimum, maximum; midnight and a clock change; right-to-left text and
  emoji; two people taking the last item.
- Another tenant's data. A webhook's bad signature, and the same message twice. A payment repeated with the same key. A prompt's text
  against a saved copy. A call between services: `contract-test`.
- Every fixed bug: its test first, failing on the old code, in the same commit as the fix.

## Shape

```ts
describe('CreateOrder', () => {
  it('creates a pending order', async () => {
    const orders = new InMemoryOrderRepo();
    const sut = new CreateOrder(orders, new FakeClock('2026-01-01'));

    const { id } = await sut.run({ customerId: 'c1', items: [anItem()] });

    expect(await orders.findById(id)).toMatchObject({ status: 'pending', createdAt: new Date('2026-01-01') });
  });

  it('refuses an order with no items', async () => {
    const sut = new CreateOrder(new InMemoryOrderRepo(), new FakeClock('2026-01-01'));

    await expect(sut.run({ customerId: 'c1', items: [] })).rejects.toThrow(EmptyOrderError);
  });
});
```

Arrange, act, assert, with a blank line between. One idea each. The name says the behaviour, not the method.

## The same result every time

- Time: the project's fake clock. Random values and ids: a seed or an injected source. Files: a temporary folder.
- Database: a rolled-back transaction, a truncate, or one database per worker. No test needs another to run first.
- `await` every promise you assert on: `await expect(p).rejects.toThrow(Type)`. Never `promise.then(r => expect(…))` or an assertion inside
  `setTimeout`.
- Something that happens later: poll for it with a limit (`waitFor(…, { timeout: 2000 })`), never a sleep.

## Data

Builders with safe defaults, where the test sets only what it is about (`test-factories`). A fixture file is named by its scenario:
`order-with-partial-payment`, not `order1`. No large JSON inside a test.

End-to-end tests use the real server and database with outside services faked, and cover the main path and its main refusals (400,
401, 404), not every branch.

## Before you say done

Run `coverage-gap` on the change for lines no test ran (money, auth, tenant first; plain getters are fine), then break the code and see
the test go red (`mutation-probe`). No coverage target. No `.only`. No skip without an owner, a reason and a date.

## Output

```
Tests written for: <change>
Files:     <path> (unit | integration | e2e)
Cases:     normal: … · error: … · limit: … · tenant: …
Doubles:   fake: … · mock: … (at which interface)
Coverage:  <before> → <after>, from <the command run> | not measured
Left out:  <path:line>, <why>
Strength:  <what was broken, which test went red> | not measured
```
