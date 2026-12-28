---
name: assertion-strength-scan
description: "Finds tests that cannot fail: no or weak assertion, only a call checked, an assertion never awaited or reached, a swallowed failure, an expected value taken from the code. For test quality. Not tests that never run (suite-execution-scan)."
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: assertion-strength-scan

The test runs and passes, and would still pass if the code were wrong.

**Small target (about 60 files or fewer): read every test file whole and put each class to every case.** Larger: `bash <this skill's base directory>/scripts/assertion-strength-scan.sh <root>`; group **N** feeds **§ N**, group 0 is context, `NOT-RUN` was not searched. It finds JS cases by their indentation, so read unformatted files by hand. No Bash: search by hand, `checked (manual)`.

Take the runner and its **major version** from the lockfile (it decides § 3), then its file, with the lint rules and the strict switch: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md), [`rust`](references/rust.md).

**A finding** runs in CI, claims behaviour a change could break, and is the only test of it at any level: read every other test of that function first. A helper or a supertest chain may assert: open it before you say "no assertion". Style and the text of a log line never are. Rows of `oracle-check.py` tagged `§16 status-4xx` or `§16 2xx-paired` close in bulk.

## Classes (the number is the §)

High on a money, auth, tenant or write path; one step up when this diff added the case.

1. **No assertion, weak assertion, always true** (else medium). Would a wrong value of the right type pass? Also `assertThat(x)` with no ending, `assertTrue(x, 4)`. Safe: existence is the behaviour (a `getBy*` query, an exact `null`); a guard before a value check; `not.toThrow` beside a rejection test; a status on a refusal test.
2. **Only a call is checked** (medium; high for a bare count on a write), though the code returns or stores something. Safe: the call is the outcome (a mail, an event on a port the project owns) and its arguments are pinned.
3. **Assertion never awaited or never reached** (high). Follow every path to the end of the case:
   - an un-awaited `.resolves`, `.rejects`, async matcher, `expect(locator)` or coroutine. Vitest 5 fails it; Vitest 4 and Jest can pass it. Safe: assigned and awaited later.
   - `expect` only in a `catch` when the call may not throw. Safe: `expect.assertions(n)`, a `fail()` after the call.
   - `expect` in a callback, an `if`, or a loop over rows that may be empty. Safe: the length is asserted first.
   - JUnit `expected=`; Go `t.Fatal` or `require` in a goroutine; an `async void` test.
4. **The test swallows its own failure** (high). `expect.hasAssertions()` does not see it. Safe: a `.catch` on teardown.
5. **Expected value taken from the code under test** (high): the same call on both sides, a helper that copies the formula, a mocked value compared with itself though the code should transform it. Safe: a round trip, an adapter that only passes the value on.
6. **Snapshot as the only check** (medium; high for money logic, or when a script CI runs rewrites it: `jest -u`, 6c). Safe: small and reviewed; a characterization snapshot.

## Proof

On a scratch copy; end with `git diff --exit-code`. Never a `throw`: it fails any test.
- **Break the code:** a wrong value of the right type. Still green: proven. Red: refuted.
- **Flip the assertion** (§§ 3, 4): change the expected value. Still green: never checked. On Jest run it beside another file, with CI's flags.
- **Strict switch:** the stack file's one turns whole groups red at once.

Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V54 to V60. Safe shapes: [`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 1 to 24. The fix pins what the spec says, never what the code returns today, and never deletes, skips or loosens a test.

A mocked subject or a loose double → `test-double-scan`. An assertion removed by this diff → `test-integrity.py`.

## Output

```
assertion-strength-scan: jest 30 (api), vitest 4 (web); oracle-check: installed
1. test/invoice.spec.ts:41                                            [report-with-fix]  high
   § 1 toBeDefined is the only check of InvoiceService.total (src/invoice.service.ts:58). Made to return 0: green.
   Fix: expect(total).toBe(4_275), worked out from the spec's example.
Verification: 12 candidates, 1 finding, 1 unconfirmed, 10 cleared
Class coverage: § 1 checked (8 → 1) · § 2 checked (3 → 0) · … · § 6 N/A (no snapshots)
```

`[report-flagged]`: one link unproven, named with the command that settles it. Every class is printed: `checked`, `checked (manual)`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed (n)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and tag it `self-verified`.
