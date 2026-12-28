---
name: test-double-scan
description: "Finds test doubles that lie: the code under test mocked, untyped or loose doubles, mocks of libraries the project does not own, an emulated database, shipped code that behaves differently under test. For tests that pass while production breaks."
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: test-double-scan

The test checks a stand-in, not the product.

**Small target (about 60 files or fewer): read every test, test helper and shipped file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/test-double-scan.sh <root>`; group **N** feeds **§ N**, group 0 is context, `NOT-RUN` was not searched. It cannot see a test named after behaviour that mocks its own subject, a double built in a helper (one line, many callers: count them), an alias or barrel path, a special case written as a lookup table. No Bash: search by hand, `checked (manual)`.

Take the production database from compose, Terraform or the ORM config, and the mock library from the lockfile, then its file: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`dotnet`](references/dotnet.md).

**A finding** decides the test's verdict, can disagree with the real thing, and no other test at any level uses the real one on the same behaviour (name that test before you clear it). High on a money, auth, tenant or write path.

## Classes (the number is the §)

1. **The code under test is the mock** (high): `@patch("app.billing.pay")` and then `pay()`; a spy whose stubbed method is the one asserted. Is the function the test calls the real one? Safe: a partial mock (`requireActual`) that keeps it real.
2. **Doubles nothing checks** (medium): a cast `as unknown as Repo`, `MagicMock()` with no `spec`, `RETURNS_DEEP_STUBS`, `mock.Anything`, Moq's default loose mode. Compare its methods with today's interface: a renamed method still "works" here. Drift found: a finding. No drift today: hardening. Safe: `as any` to build a deliberately bad input. Fix: `satisfies Partial<Repo>`, `create_autospec`, strict stubs.
3. **Doubles of what the project does not own** (medium; high for money or auth payloads): a mocked `axios` or `EntityManager` that assumes how the library answers (null or throw, retry, flush); an HTTP body written by hand that the provider no longer sends. Safe: a port the project owns; a body checked from the schema; a real-library test of the same path. Fix: a port in front, the adapter tested against the real thing.
4. **Another engine than production's** (high when the code relies on a constraint, lock or transaction; else medium): SQLite, H2, `pg-mem` for Postgres; the repository overridden inside a test named integration; a rolled-back test that never flushes or reaches `on_commit`. Which rule of the real engine does this test claim? Safe: the production engine in a container; PGlite for plain SQL on one connection, not for locks.
5. **Shipped code that knows it is tested** (high when it skips a guard, a check or a write; else medium): `NODE_ENV === 'test'`, `settings.TESTING`, `SKIP_AUTH`; a test helper imported by a shipped module. Report the shipped line. Fix: pass the clock, verifier or transport in.
6. **Shipped code that answers the test** (high): a branch on a test's own input (`if (qty === 7) return 3`), an equality that answers a constant, an answer by call count. Safe: a value with a meaning in the domain. Found in a fix made by an agent: that fix fails.

## Proof

- § 1: break the real function; the test stays green.
- § 2: type the double and compile. In bulk, in a scratch worktree, rewrite each `} as unknown as T` to `} satisfies Partial<T> as unknown as T` and run `tsc --noEmit`: every error is a drifted double.
- §§ 3, 4: the same test against the real library, schema or engine fails where the double passed.
- § 5: the same input with the test flag off gives another result. § 6: the next value (8 for 7) gives another rule.

Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V70 and V72. Safe shapes: [`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 5, 20, 21, 39, 40. The fix makes the double honest; it never deletes the test, loosens it or adds a special case.

A call checked instead of a result, or a mock compared with itself → `assertion-strength-scan` §§ 2, 5. No contract test at all → `coverage-gap` § 6.

## Output

```
test-double-scan: jest 30 (api), vitest 4 (web); production Postgres 17; e2e on a container
1. test/open-session.spec.ts:31                                      [report-with-fix]  high
   § 2 { findById } as unknown as SessionRepository; the interface now has findOne. Typed: compile error at :31.
   Fix: satisfies Partial<SessionRepository>, and assert the stored session.
Verification: 11 candidates, 1 finding, 1 unconfirmed, 9 cleared
Class coverage: § 1 checked (2 → 0) · § 2 checked (6 → 1) · … · § 6 checked
```

`[report-flagged]`: one link unproven, named with its command. All six classes are printed: `checked`, `checked (manual)`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed (n)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and tag it `self-verified`.
