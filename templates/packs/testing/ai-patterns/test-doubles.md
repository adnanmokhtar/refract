---
name: test-doubles
description: "Pattern: Test Doubles (Mocks, Stubs, Fakes, Spies)"
kind: ai-pattern
pack: testing
---

# Pattern: Test Doubles (Mocks, Stubs, Fakes, Spies)

> **Hard rule:** replace only what the code depends on, at an interface the project owns. Never the code under test, and never its inner helpers.

When state matters, in this order: a **fake** (a small working version: a repository, a queue, a clock), a **stub** (fixed answers, when the answer is not the point), a **spy**, a **mock** (the calls are asserted: only for an outside service, where the call is the outcome). No double at all for pure functions, value objects, and anything whose double would be nearly the real thing.

```ts
class InMemoryUserRepo implements UserRepo {          // the interface keeps it honest
  private users = new Map<string, User>();
  async save(u: User) { this.users.set(u.id, u); }
  async findById(id: string) { return this.users.get(id) ?? null; }
}
```

## Rules

- **Typed or checked against the real thing** (`implements`, `spec=`, `instance_double`). An unchecked double keeps passing after the real method is gone.
- **It answers only what the real one could:** the whole shape, error cases too. No half-mocked object, none shared between tests.
- **What you do not own** (an SDK, an ORM, the framework) goes behind your own interface, and you fake that. Fake HTTP at the network edge.
- **An integration test uses the production database engine.** Another differs on constraints, locks, collation and JSON. An in-memory repository is for unit tests.
- **Time, random values and ids** come from the project's fake clock or an injected source, never a patched global.
- **Assert the outcome** when there is one: the saved row, not `query was called with "SELECT …"`.
- **No test branch in shipped code** (`if (isTest)`).

`test-double-scan` finds breaches. Your stack's mock and HTTP-fake libraries: the pack's `STACK.md`.
