---
name: test-double-scan
description: Use when asked whether mocks can be trusted, or when tests pass and production breaks. Finds doubles that lie. The code under test mocked, untyped or loose doubles, mocks of libraries the project does not own, an emulated database, and shipped code that behaves differently under test.
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: test-double-scan

The fault: the test checks a stand-in, not the product. The stand-in replaces the code under test, or it no longer matches the real thing, or
the shipped code knows it is being tested.

## Run

1. **Small target (about 60 files or fewer): read every test, test helper and shipped file whole and put each class below to it.** Larger:
   run `bash <this skill's base directory>/scripts/test-double-scan.sh <root>` (installed as `.claude/skills/test-double-scan/scripts/`). Group **N**
   feeds class **§ N**; group 0 is context; `NOT-RUN` was not searched. No Bash: Grep for the words each class names, and mark it
   `checked (manual)`.
2. Read the production database from compose, Terraform or the ORM config, and the mock library from the lockfile. Then open the stack file:
   [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md),
   [`dotnet`](references/dotnet.md). It names the checked double, the loose shape and the real engine to use. Ruby and PHP: read the double library in use.
3. For each hit follow the double to the real thing it stands for, and look for another test that uses the real one.

What the script cannot see: a test named after behaviour that mocks its own subject; a double built in a helper (one line, many
callers: count them); an alias or barrel path; a special case written as a lookup table.

**A finding** decides the test's verdict, can disagree with the real thing, and no other test at any level uses the real one on the same behaviour
(name that test before you clear it).

## Classes

High on a money, auth, tenant or write path that no other level pins.

### 1. The code under test is the mock
High. `jest.mock('./orders.service')` in that service's own test; `@patch("app.billing.pay")` and then `pay()`; a spy whose stubbed method is the
one asserted. Ask: is the function the test calls the real one? Safe: a partial mock (`requireActual`) that keeps it real. Fix: mock the
collaborators only.

### 2. Doubles nothing checks
Medium. A literal cast `as unknown as Repo` or `as any`; `MagicMock()` with no `spec`; `RETURNS_DEEP_STUBS`, `relaxed = true`, `mock.Anything`, Moq's
default loose mode. Compare its methods with today's interface: a renamed method still "works" here. Drift found: a finding. No
drift today: hardening. Safe: `as any` to build a deliberately bad input. Fix: a typed double (`satisfies Partial<Repo>`, `create_autospec`, strict stubs).

### 3. Doubles of what the project does not own
Medium; high for money or auth payloads. A mocked `axios`, `EntityManager` or `requests` that assumes how the library answers (null or throw, retry,
flush); an HTTP body written by hand that the provider no longer sends. Safe: a port the project owns; a body typed or checked from the schema;
a real-library test of the same path. Fix: put a port in front and test the adapter against the real thing.

### 4. Another engine than production's
High when the code relies on a constraint, lock or transaction; else medium. SQLite, H2, `pg-mem` or an in-memory provider for Postgres; the repository
overridden inside a test named integration or e2e; a rolled-back test that never flushes or reaches `on_commit`. Ask: which rule of the real engine
does this test claim (unique, foreign key, length, `ON CONFLICT`, JSON, locking)? Safe: the production engine in a container; PGlite for
plain SQL on one connection, not for locks; SQLite when production is SQLite; mocks of outside services only.

### 5. Shipped code that knows it is tested
High when it skips a guard, a check or a write; else medium. `NODE_ENV === 'test'`, `settings.TESTING`, `JEST_WORKER_ID`, a `SKIP_AUTH` switch; a test helper imported
by a shipped module. Report the shipped line. Fix: pass the clock, verifier or transport in, and give the test a double.

### 6. Shipped code that answers the test
High. A branch on a test's own input (`if (qty === 7) return 3`); an equality or conversion that answers a constant; an answer by call
count. Safe: a value with a meaning in the domain (a status, an error code, a protocol word). Found in a fix made by an agent: that fix fails.

## Proof

- § 1: break the real function; the test stays green (*Break the SUT*).
- § 2: type the double and compile (*Interface conformance*). In bulk, in a scratch worktree, rewrite each `} as unknown as T` to
  `} satisfies Partial<T> as unknown as T` and run `tsc --noEmit`: every error is a drifted double.
- §§ 3, 4: the same test against the real library, schema or engine fails where the double passed.
- § 5: the same input with the test flag off gives another result. § 6: the next value (8 for 7) gives another rule.

Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V70 and V72. Safe shapes: [`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 5, 20, 21,
39, 40. The fix makes the double honest; it never deletes the test, loosens it or adds a special case.

## Not here

A call checked instead of a result, or a mock compared with itself → `assertion-strength-scan` §§ 2, 5. No contract test at all → `coverage-gap` § 6. Shared
fixtures → `flake-source-scan` § 5.

## Output

```
test-double-scan: jest 30 (api), vitest 4 (web); production Postgres 17; e2e on a container
1. test/open-session.spec.ts:31                                      [report-with-fix]  high
   § 2 { findById } as unknown as SessionRepository; the interface now has findOne. Typed: compile error at :31.
   Fix: satisfies Partial<SessionRepository>, and assert the stored session.
Verification: 11 candidates, 1 finding, 1 unconfirmed, 9 cleared
Class coverage: § 1 checked (2 → 0) · § 2 checked (6 → 1) · § 3 checked · § 4 checked · § 5 checked · § 6 checked
```

`[report-with-fix]`: followed to the real thing and proven, or settled by reading both sides. `[report-flagged]`: one link unproven, named with its command. All six
classes are printed: `checked`, `checked (manual)`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed (n)`. A high row is confirmed by a second reader
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass yourself and tag it `self-verified`.
