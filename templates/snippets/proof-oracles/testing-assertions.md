# Proof oracles: testing, tests that cannot fail

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Does the suite stay green while something is wrong? Probe on a scratch branch or worktree, never commit the probe, and prove the restore with `git diff --exit-code` on the probed files. A fix never weakens an assertion, raises a timeout or skips a test to get green. Settled questions: [`../precedents/testing.md`](../precedents/testing.md).

## Oracles

- **Break the SUT** (V54–V56, V59, V60, V71, V73): the function the test claims returns a wrong value of the right type; the test stays green before the fix and goes red after. Never a `throw`: a throwing body fails even an existence-only test
- **Assertion flip** (V57–V59): the test's own expected value, changed in a scratch copy, must turn it red; green means the assertion never runs, is not awaited, or is swallowed
- **Strictness switch** (V54, V57, V61): a runner flag that refuses the class fails the run before the fix and passes after

## Break the SUT

Back up the file, make the function return a wrong value, run only the tests that claim it, restore, `git diff --exit-code`. Three
probes per class variant: a constant, an empty or zero value, an off-by-one or the wrong enum member. The fix passes only when all
three go red. For an interaction-only test keep the call and change what the SUT returns or persists; for a mock echo change the
transformation. `mutation-probe` automates this.

## Assertion flip

Change the expected literal under review (`toBe(200)` → `toBe(299)`) in a scratch copy: the test must fail. The cheapest oracle for
an assertion that is unreached, un-awaited or swallowed. Run it with the file set and flags the CI job uses: Jest 30 masks a
floating failure only beside another file or under `--forceExit` ([`precedents/testing.md`](../precedents/testing.md) § 2).

## Old test on new code, and the anti-cheat rule

```bash
B=$(git merge-base HEAD origin/main)
git show "$B":test/orders.spec.ts > test/orders.base.spec.ts && npx jest test/orders.base.spec.ts; rm test/orders.base.spec.ts
```

Red while the edited test is green means the change moved the oracle to fit the code.

**A fix to a test finding fixes the test or the gate, never by weakening an oracle.** Each change to an existing expected value,
matcher, skip, snapshot, threshold, ignore glob or retry setting cites the spec and passes old-test-on-new-code. Not a fix: a new
skip, `.only`, `xfail` or quarantine; fewer assertion lines; a snapshot rewritten wholesale; a longer timeout, a sleep, a retry;
mocking the SUT; production code special-cased for a test (`NODE_ENV === 'test'`, a literal from a test, an equality override).
`.claude/scripts/test-integrity.py` and `.claude/scripts/oracle-check.py` (repo-baseline), when installed, run on the fix's own diff
and must report nothing. When spec and test disagree, stop and escalate: an explicit escalate exit cut test-tampering on impossible
tasks from 54% to 9% (GPT-5, ImpossibleBench, arXiv 2510.20270).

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

- setup, a log or a call only; an assertion inside a helper that is not an assertion function; an assertion only in `afterEach`
- a weak matcher as the sole check: defined, truthy, not null, not thrown, `toBeInstanceOf`, length above 0, RSpec `to be`, `assert!(r.is_ok())`, and their twins in every framework; a 2xx-only status on an endpoint whose body is the behaviour
- probes: a constant of the right type, an empty or zero value, an off-by-one, the wrong enum member: all red after the fix

### V55. Interaction-only assertion: break the SUT

- a call count with no arguments pinned (`toHaveBeenCalled()`, `verify(mock).save(any())`, gomock `Any()`) where the SUT returns or persists a checkable value
- probes: a wrong value returned or persisted with the call still made; a wrong argument to the collaborator

### V56. Tautology, mirror and echo: break the SUT

- expected = SUT(same input), or computed with a copy of its algorithm; a mocked return echoed back through a SUT that transforms it
- `assert (cond, "msg")` is a tuple, always true; `assertTrue(x, y)` takes `y` as the message
- the fix uses literals derived without the implementation: the spec, a worked example, an independent reference

### V57. Unreached or un-awaited assertion: assertion flip, strictness switch

- un-awaited `.resolves` / `.rejects`, Playwright `expect(locator)`, `expect.poll`, `test.step`, `fc.asyncProperty`, user-event v14 calls, `findBy*` / `waitFor`; `assert coro()`; an un-awaited SUT call then an assertion; an `async void` test (xUnit1048 / 1049, MSTEST0040); `Assert.ThrowsAsync` without `await`; a Kotlin coroutine test without `runTest`
- an `expect` only inside a `catch` never entered, a callback never called, a branch choosing the matcher, or a loop over a possibly empty collection; Python `assert all([])`
- assert-based Python helpers under `PYTHONOPTIMIZE`; JUnit 4 `@Test(expected = …)`, which passes when any statement throws; Go `t.Fatal` or `require` from a goroutine
- the verdict depends on the installed runner major ([`precedents/testing.md`](../precedents/testing.md) § 1–3)

### V58. Swallowed failure: assertion flip

- a `catch` or `except` around the assertion that takes its error (`Throwable`, `AssertionError`, `except Exception: pass`, `suppress(AssertionError)`); `.catch(() => {})` on a chain holding an `expect`; Go `recover()` in a test; `Mock(unsafe=True)`, which turns off the mock typo guard

### V59. Assertion-API misuse: assertion flip, break the SUT

- no terminal call: AssertJ or Truth `assertThat(x);`, RSpec `expect(x)`, `verify(mock)`, `m.assert_called_once` without parentheses; `verify(mock.m())`; `when(…)` without `then…`
- too wide: a bare `#[should_panic]`, `raises(Exception)` or `toThrow()` where a type or message is the contract; a multi-statement `pytest.raises` block; Go `t.Error` followed by a nil dereference

### V60. Snapshot as the sole or rewritten oracle: break the SUT with the snapshot kept

- a snapshot (file, inline, syrupy, insta, go-snaps, Verify, ApprovalTests) as the only assertion on new logic; a whole rendered tree; unscrubbed ids and timestamps
- snapshot writing wired into scripts or CI: `-u`, `--updateSnapshot`, `--update-snapshots`, `--snapshot-update`, `cargo insta accept`, `INSTA_UPDATE=always`
- proof: revert the SUT change and keep the new snapshot: it must fail meaningfully; two clean runs produce no snapshot diff

### V66. Surviving mutant or pseudo-tested method: mutant kill

- **Proof**: a tool mutant on the line survives before the fix and is killed after, with its sibling operators on that line
- relational, a condition forced `true` or `false`, negation, `&&` ↔ `||`, ±1 and `+` ↔ `-`, the return value (null, 0, empty, default), statement and block removal; a method whose emptied or constant-returning body fails nothing (Descartes)
- an equivalent mutant is dismissed with a stated reason ([`precedents/testing.md`](../precedents/testing.md) § 41)

### V71. Missing negative and error-path tests: seeded violation

- **Proof**: the guard, predicate or error branch removed on a scratch branch leaves the suite green before the fix; the new negative test turns it red
- authorization: another user, another tenant, no role, an expired or revoked token, on every route of the family (QG-3)
- error branches: each typed error and mapped status asserted for type and external shape; the injected failure of each dependency the path calls
- boundaries: min − 1, min, max, max + 1, empty, null, non-ASCII
