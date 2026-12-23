---
name: assertion-strength-scan
description: Use when asked whether tests would catch a break, or to review test quality before a rewrite. Finds tests that cannot fail. No or weak assertion, only a call checked, an assertion never awaited or never reached, a swallowed failure, an expected value taken from the code under test, a snapshot as the only check.
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: assertion-strength-scan

The fault: the test runs and passes, and it would still pass if the code were wrong.

## Run

1. **Small target (about 60 files or fewer): read every test file whole and put each class below to every case.** Larger: run
   `bash <this skill's base directory>/scripts/assertion-strength-scan.sh <root>` (installed as
   `.claude/skills/assertion-strength-scan/scripts/`). Group **N** feeds class **§ N**; group 0 is context; `NOT-RUN` was not searched.
   No Bash: Grep for the words each class names, and mark it `checked (manual)`.
2. Read the runner and its major version from the lockfile, then open its stack file: [`node`](references/node.md),
   [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md),
   [`dotnet`](references/dotnet.md), [`rust`](references/rust.md). It holds the lint rules that find these and the strict switch.
3. For each hit read the case, then the function it calls, then every other test of that function.

Two traps. A helper may assert (`expectOrderTotal(…)`, a supertest chain): read it before you say "no assertion". The script finds
JS cases by their indentation, so unformatted files are read by hand. Rows of `oracle-check.py` tagged `§16 status-4xx` or `§16 2xx-paired`
close in bulk.

**A finding** runs in CI, claims behaviour a change could break, and is the only test of it at any level. Text of a log line is not behaviour.

## Classes

High on a money, auth, tenant or write path; one step up when this diff added the case.

### 1. No assertion, weak assertion, always true
High on such a path, else medium. No check at all; only `toBeDefined`, `is not None`, truthy, `not.toThrow`; `assertThat(x)` with no
ending, `assertTrue(x, 4)`. Ask: would a wrong value of the right type pass? Safe: existence is the behaviour (a lookup, a `getBy*`
query, an exact `null`); a guard before a value check; `not.toThrow` paired with a rejection test; a status on a refusal test.
Fix: the exact value, worked out from the spec.

### 2. Only a call is checked
Medium; high for a count-only check on a write or money path. `expect(repo.save).toHaveBeenCalled()` while the code saves a wrong total. Ask: does the code
return or store something? Safe: the call is the outcome (a mail, an event, an audit line on a port the project owns) and its
arguments are pinned; `not.toHaveBeenCalled`. Fix: pin the arguments, or check the stored state.

### 3. Assertion never awaited or never reached
High. Follow every path to the end of the case.
- `expect(p).resolves…` or `.rejects…`, an async matcher, a web-first `expect(locator)` or a coroutine with no `await` or `return`.
  Vitest 5 fails it; Vitest 4 and Jest can pass it. Safe: assigned and awaited later.
- `expect` only inside a `catch`, when the call may not throw. Safe: `expect.assertions(n)`, a `fail()` after the call.
- `expect` in a callback, a loop over rows that may be empty, or an `if`. Safe: the length is asserted first.
- JUnit `expected=`; Go `t.Fatal` or `require` in a goroutine; an `async void` test.

Fix: `await` it; `expect(() => f()).toThrow(X)`; assert the length before the loop.

### 4. The test swallows its own failure
High. A `try` around an assertion with an empty or tolerant `catch`; `except: pass`; `catch (Throwable)`; `.catch(() => undefined)` in a chain that asserts.
`expect.hasAssertions()` does not see this one. Safe: the same `.catch` on teardown with no assertion in it.

### 5. Expected value taken from the code under test
High. The same call on both sides; a helper that copies the formula; a mocked value returned and compared with itself while the code is
meant to transform it. Safe: a deliberate determinism or round-trip check; an adapter that only passes the value on. Fix: a literal
from a worked example.

### 6. Snapshot as the only check
Medium; high when it is the only check of money logic, or when a script CI runs rewrites it (`jest -u`, 6c). Safe: small, stable and reviewed;
a characterization snapshot taken before a refactor. Fix: assert the figure, keep a small snapshot.

## Proof

Run each on a scratch copy, never with a `throw`; end with `git diff --exit-code`.
- **Break the code:** return a wrong value of the right type. The case stays green: proven. It turns red: refuted.
- **Flip the assertion** (§§ 3, 4): change the expected value. Still green: it is never checked. On Jest run it beside another file, with CI's flags.
- **Strict switch:** the stack file's one turns whole groups red at once. `mutation-probe` measures the lines that matter most.

Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V54 to V60. Safe shapes:
[`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 1 to 24. Style (names, magic numbers, several asserts) is never a finding.
The fix pins what the spec says, never what the code returns today, and never deletes, skips or loosens a test.

## Not here

A test that never runs → `suite-execution-scan`. A mocked subject or a loose double → `test-double-scan`. Clocks and sleeps →
`flake-source-scan`. A path with no test → `coverage-gap`. An assertion removed by this diff → `test-integrity.py`.

## Output

```
assertion-strength-scan: jest 30 (api), vitest 4 (web); oracle-check: installed
1. test/invoice.spec.ts:41                                            [report-with-fix]  high
   § 1 toBeDefined is the only check of InvoiceService.total (src/invoice.service.ts:58). Made to return 0: green.
   Fix: expect(total).toBe(4_275), worked out from the spec's example.
Verification: 12 candidates, 1 finding, 1 unconfirmed, 10 cleared
Class coverage: § 1 checked (8 → 1) · § 2 checked (3 → 0) · § 3 checked · § 4 checked · § 5 checked · § 6 N/A (no snapshots)
```

`[report-with-fix]`: the proof ran and the case stayed green, or the code read alone settles it (a floating promise on a known
version). `[report-flagged]`: one link unproven, named with the command that settles it. All six classes are printed: `checked`,
`checked (manual)`, `N/A (<reason>)`, `blocked (<reason>)`, or `Live, unreviewed (n)` with the command that goes on. A high row is confirmed by a
second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass yourself and tag it `self-verified`.
