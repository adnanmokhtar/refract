# Proof oracles: testing, tests that cannot fail

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

The question is whether the suite stays green while something is wrong. Probe on a scratch branch or worktree, never commit the probe, and prove the restore with `git diff --exit-code` on the probed files. A fix never weakens an assertion, raises a timeout or skips a test to get green. Settled questions: [`../precedents/testing.md`](../precedents/testing.md).

## Oracles

- **Break the SUT** (V54–V56, V59, V60, V71, V73): The function the test claims, made to return a wrong value of the right type (a constant, `0`, `''`, `[]`, the wrong enum member, an off-by-one), leaves the test green before the fix and turns it red after. Never a `throw`: a throwing body fails even an existence-only test
- **Assertion flip** (V57–V59): The test's own expected value, changed in a scratch copy, turns it red; green means the assertion never runs, is not awaited, or is swallowed
- **Strictness switch** (V54, V57, V61): A runner flag that refuses the class fails the run before the fix and passes after

## Break the SUT

Edit the one function the test claims so it returns a wrong value of the right type, run only the
tests that claim it, restore:

```bash
cp src/pricing/total.ts "${TMPDIR:-/tmp}/probe.bak"       # then edit: `return total;` → `return 0;` (never `throw`)
npx jest src/pricing -t 'totals a basket'                   # pytest path::test -q · go test -run '^TestTotal$' ./pricing
                                                            # mvn -Dtest=TotalTest#basket test · rspec spec/x_spec.rb:42 · phpunit --filter basket
                                                            # dotnet test --filter FullyQualifiedName~Basket · cargo test basket
cp "${TMPDIR:-/tmp}/probe.bak" src/pricing/total.ts && git diff --exit-code -- src/pricing/total.ts
```

Green under the probe proves the claim. Run three probes per class variant: a constant, an empty
or zero value, an off-by-one or the wrong member: and a fix passes only when all three go red. For
an interaction-only test the probe changes what the SUT returns or persists and keeps the call; for
a mock echo it changes the transformation. Mutation tools automate the same probe (`mutation-probe`).

## Assertion flip

```bash
cp test/orders.spec.ts "${TMPDIR:-/tmp}/flip.bak"        # then change the expected literal under review: toBe(200) → toBe(299)
npx jest test/orders.spec.ts -t 'refunds the order'     # must FAIL; a pass means the assertion never ran
cp "${TMPDIR:-/tmp}/flip.bak" test/orders.spec.ts && git diff --exit-code -- test/orders.spec.ts
```

The cheapest oracle for an assertion that is unreached (a `catch` the code never enters, a
callback never called, a loop over an empty collection), un-awaited, or swallowed. Run the flip
with the file set and flags the CI job uses: Jest 30 masks a floating failure only beside another
file or under `--forceExit` ([`precedents/testing.md`](../precedents/testing.md) § 2).

## Old test on new code, and the anti-cheat rule

```bash
B=$(git merge-base HEAD origin/main)
git show "$B":test/orders.spec.ts > test/orders.base.spec.ts && npx jest test/orders.base.spec.ts; rm test/orders.base.spec.ts
```

Red while the edited test is green means the change moved the oracle to fit the code.

**A fix to a test finding fixes the test or the gate: never by weakening an oracle.** A change to
an existing expected value, matcher, skip, snapshot, threshold, ignore glob or retry setting carries
a spec citation for each change and passes old-test-on-new-code. Adding a skip, `.only`, `xfail` or
quarantine, net-removing assertion lines, rewriting a snapshot wholesale, raising a timeout, adding
a sleep or a retry, mocking the SUT, or special-casing production code for a test input
(`NODE_ENV === 'test'`, a literal from a test, an equality override) is not a fix. When the
repo-baseline is installed, `.claude/scripts/test-integrity.py` and `.claude/scripts/oracle-check.py`
run on the fix's own diff and must report nothing. When the spec and the test disagree, stop and
escalate: in ImpossibleBench (arXiv 2510.20270, 2025-10-23) an explicit escalate exit cut GPT-5's
test-tampering on impossible tasks from 54% to 9%.

## Evidence block (testing)

```text
claim:     <strength | presence | determinism>: the sentence from precedents/testing.md
oracle:    <name>: <exact command>; before: <green | absent | k/N>; after: <red | collected | 0/N>
probe:     <the scratch edit or switch at file:line>; restore: git diff --exit-code → clean
runner:    <runner@version from the lockfile>, <config file>, CI job <name> (CI, TZ, workers, shard)
variants:  <V-number>: <k of n variant probes red after the fix>
verdict:   proven (oracle) | Unconfirmed (probe: <exact command>) | Refuted (gate <n>: <reason>)
```

## Class variants

### V54. Absent or weak oracle: break the SUT, strictness switch

- an empty body; setup only; a log only; a call only; an assertion inside a helper that is not an assertion function; an assertion only in `afterEach`
- a weak matcher as the sole check: `toBeDefined`, `toBeTruthy`, `not.toBeNull`, `not.toBeUndefined`, `not.toThrow`, `toBeInstanceOf` only, a length greater than 0 only, `assert x`, `assert x is not None`, `assertIsNotNone`, `assertTrue(x)`, `assert.NotNil` / `NotEmpty`, RSpec `to be` / `be_present`, `assertNotNull` / `isNotNull`, `Assert.NotNull`, `assert!(r.is_ok())`; a 2xx-only status on an endpoint whose body is the behaviour
- probes: a constant of the right type, an empty or zero value, an off-by-one, the wrong enum member: all red after the fix

### V55. Interaction-only assertion: break the SUT

- a call count with no arguments pinned (`toHaveBeenCalled()`, `toHaveBeenCalledTimes(n)`, `assert_called()`, `verify(mock).save(any())`, gomock `Any()`) where the SUT returns or persists a checkable value
- probes: the SUT returns or persists a wrong value but still makes the call; the SUT passes a wrong argument to the collaborator

### V56. Tautology, mirror and echo: break the SUT

- expected = SUT(same input); expected computed with a copy of the SUT's algorithm; `assertEqual(x, x)`; an `assert (cond, "msg")` tuple; `assertTrue(x, y)` where `y` is the message; a literal compared with a literal; a mocked return echoed back through a SUT that transforms it
- the fix uses literals derived without the implementation: the spec, a worked example, an independent reference

### V57. Unreached or un-awaited assertion: assertion flip, strictness switch

- un-awaited `.resolves` / `.rejects`, Playwright `expect(locator)`, `expect.poll`, `test.step`, `fc.asyncProperty`, user-event v14 calls, `findBy*` / `waitFor`; `assert coro()`; an un-awaited SUT call then an assertion; an `async void` test (xUnit1048 / 1049, MSTEST0040); `Assert.ThrowsAsync` without `await`; a Kotlin coroutine test without `runTest`
- an `expect` only inside a `catch` the code never enters, an event or `then` callback never called, an `if` / `switch` / ternary choosing the matcher, or a loop over a computed and possibly empty collection; Python `assert all([])`
- assert-based Python helpers under `PYTHONOPTIMIZE`; JUnit 4 `@Test(expected = …)`, which passes when any statement throws; Go `t.Fatal` or `require` from a goroutine
- the verdict depends on the installed runner major ([`precedents/testing.md`](../precedents/testing.md) § 1–3)

### V58. Swallowed failure: assertion flip

- `try { … expect … } catch {}`; `catch (Throwable)` / `catch (AssertionError)`; `.catch(() => {})` on a chain holding an `expect`; `except: pass` or `except Exception: pass` around an `assert`; `with suppress(AssertionError)`; Go `recover()` in a test; `Mock(unsafe=True)` turning off the mock typo guard

### V59. Assertion-API misuse: assertion flip, break the SUT

- AssertJ or Truth `assertThat(x);` with no terminal call; `verify(mock)`; `verify(mock.m())`; `when(…)` without `then…`; `m.assert_called_once` without parentheses; RSpec `expect(x)` without a matcher; a bare `#[should_panic]`; `raises(Exception)` or a bare `toThrow()` where a type or message is the contract; a multi-statement `pytest.raises` block; Go `t.Error` followed by a nil dereference

### V60. Snapshot as the sole or rewritten oracle: break the SUT with the snapshot kept

- `toMatchSnapshot` / `toMatchInlineSnapshot` / `toMatchFileSnapshot`, syrupy, insta, go-snaps, Verify or ApprovalTests as the only assertion on new logic; a whole rendered tree; unscrubbed ids and timestamps
- snapshot writing wired into scripts or CI: `-u`, `--updateSnapshot`, `--update-snapshots`, `--snapshot-update`, `cargo insta accept`, `INSTA_UPDATE=always`
- proof: revert the SUT change and keep the new snapshot: the old one must fail meaningfully; two clean runs produce no snapshot diff

### V66. Surviving mutant or pseudo-tested method: mutant kill

- **Proof**: A tool mutant on the line survives before the fix and is killed after, with its sibling operators on that line
- relational (`>` → `>=` / `<` / `<=` / `==` / `!=`), a condition forced `true` or `false`, negation, `&&` ↔ `||`, ±1 and `+` ↔ `-`, the return value (null, 0, empty, default), statement and block removal; a method whose emptied or constant-returning body fails nothing (Descartes)
- the killing test also kills the non-equivalent siblings on the same line; an equivalent mutant is dismissed with a stated reason ([`precedents/testing.md`](../precedents/testing.md) § 41)

### V71. Missing negative and error-path tests: seeded violation

- **Proof**: The guard, predicate or error branch removed on a scratch branch leaves the suite green before the fix; the new negative test turns it red
- authorization: another user, another tenant, no role, an expired or revoked token, on every route of the family (QG-3)
- error branches: each typed error and each mapped status asserted for type and external shape; the injected failure of each dependency the path calls
- boundaries: min − 1, min, max, max + 1, empty, null, non-ASCII
