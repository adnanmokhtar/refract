---
name: test-doubles
description: "Pattern: Test Doubles (Mocks, Stubs, Fakes, Spies)"
kind: ai-pattern
pack: testing
---

# Pattern: Test Doubles (Mocks, Stubs, Fakes, Spies)

> **Hard rule:** replace only what the code depends on, at an interface the project owns. Never the code under test, and never its inner helpers.

| Double | What it is | Use it for |
|---|---|---|
| Fake | a small working version | a repository, queue or clock whose state matters |
| Stub | fixed answers | something read once, whose answer is not the point |
| Spy | the real object, recorded | a logger or metric you must see called |
| Mock | fixed answers, and the calls are asserted | an outside service, where the call is the outcome |
| Dummy | fills a parameter | something never used |

Order of choice when state matters: fake, stub, spy, mock. No double at all for pure functions, value objects, and anything
whose double would be nearly the real thing.

```ts
class InMemoryUserRepo implements UserRepo {          // the interface keeps it honest
  private users = new Map<string, User>();
  async save(u: User) { this.users.set(u.id, u); }
  async findById(id: string) { return this.users.get(id) ?? null; }
}

const repo = new InMemoryUserRepo();
const signup = new SignupService(repo, new FakeClock('2026-01-01'));

const { id } = await signup.run({ email: 'a@b.com' });

expect(await repo.findById(id)).toMatchObject({ email: 'a@b.com', createdAt: new Date('2026-01-01') });
```

## Rules

- **Typed or checked against the real thing** (`implements`, `spec=`, `instance_double`). An unchecked double keeps passing after the real method
  is gone.
- **Answers a real one could give:** the whole shape, error cases too. A mock that returns whatever turns the test green proves nothing.
- **What you do not own** (an SDK, an ORM, the framework) goes behind your own interface, and you fake that. Fake HTTP at the network edge.
- **The database is the production engine** in an integration test. Another engine differs on constraints, locks, collation and JSON. An in-memory
  repository is for unit tests.
- **Time, random values and ids** come from the project's fake clock or an injected source, never a patched global. Files go to a temporary folder.
- **Assert the outcome** when there is one: the count, the saved row; not `query was called with "SELECT …"`.
- **No half-mocked object,** and no double shared between tests.
- **No test branch in shipped code** (`if (isTest)`).

Checked by `test-double-scan`; asserting only calls by `assertion-strength-scan` § 2; time, random and network by `flake-source-scan`. Your
stack's mock and HTTP-fake libraries: the pack's `STACK.md`.
