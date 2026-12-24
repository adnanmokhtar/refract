---
description: "Use when tests fail now and then, pass on a re-run, or fail only in CI. Runs the suite enough times to see the flake, finds the cause, removes it, finds the same cause elsewhere, and closes with a measured bound. Never a retry or a skip. Not for writing tests (/add-test), a test that always fails (/fix-bug) or one run (/run-tests)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /flaky-test-hunt [pattern]

## 1. Start

- The suite is otherwise green. A test that always fails is `/fix-bug`'s. Right after a real fix, wait for green first.
- Read [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), the runner config, the setup files, the CI workers and shards (use the
  same here), one stable sibling test.
- **Retries already on hide the flake.** Turn them off for the hunt (`suite-execution-scan` § 6 lists them).

## 2. How many runs

A test that fails with rate `p` passes `N` runs with chance `(1-p)^N`; no failure in `N` runs means a rate under about `3/N`
(95% confidence).

| Real rate | 5 runs show nothing | Runs to see it (95%) |
|---|---|---|
| 20% | 33% of the time | 14 |
| 10% | 59% | 29 |
| 5% | 77% | 59 |
| 1% | 95% | 299 |

- **To find:** 20 runs, shuffled. More when CI is red more often than your runs are.
- **To confirm a fix:** 30 or more, and more for money, auth or tenant code. Too slow: run the fixed file alone and say so.
- **Best of all, the cause is gone:** a frozen clock, a seed, an added `await`. Then the mechanism is the proof and the runs are a check.
- **A suspected cause needs one change, not many runs:** another zone, a faked date, a new seed, network off, the test alone or in
  reverse order, twice the workers (`flake-source-scan`). Red before the fix and green after beats any count.

## 3. Run and compare

```bash
OUT=$(mktemp -d); N=20; for i in $(seq 1 $N); do <command below> || true; done   # results stay out of the repository
```

| Runner | One run, with results in a file | Order |
|---|---|---|
| Jest | `jest --randomize --seed=$i --json --outputFile=$OUT/run-$i.json` | inside a file only |
| Vitest | `vitest run --sequence.shuffle --sequence.seed=$i --reporter=json --outputFile=$OUT/run-$i.json` | shuffled |
| Mocha | `mocha --reporter json > $OUT/run-$i.json` | needs a plugin |
| Playwright | `playwright test --reporter=json > $OUT/run-$i.json` | no order flag |
| pytest | `pytest --junitxml=$OUT/run-$i.xml --randomly-seed=$i` | needs `pytest-randomly`; never `-p no:randomly` |
| Go | `go test -count=1 -shuffle=on -json ./... > $OUT/run-$i.json` | inside a package only |
| Cargo | `cargo test -- -Z unstable-options --format json --shuffle --test-threads=1 > $OUT/run-$i.json` | nightly only |

Compare the result files, not the screen. A test that changed once is flaky. **No shuffle: print `Order dependence: NOT TESTED (<runner>)`,**
never leave it out.

## 4. Cause, then every place it appears

For each flaky test name the cause: real time or zone, a random value, a fixed sleep, real network, state left by another test,
order, a promise or timer nobody waits for, a shared port or path, a browser wait. "Passes here, fails in CI" is nearly
always workers or shared data.

Then search the whole suite for that cause with `flake-source-scan` (its group for the cause; an assertion nobody awaits is
`assertion-strength-scan` § 3) and read each hit. Not installed: search by hand and say `sibling scan: inline`. The counts must
balance, each with its paths; "probably the same elsewhere" is not a count:

`N_found == N_fixed + N_explained + N_followup`

Close each flaky test with one of:

- `fix-root-cause`: the cause is removed.
- `fix-isolation`: shared state is separated; the test now passes alone and in another order.
- `flag-external`: a real outside service, now behind a fake; give the boundary's `path:line`.
- `escalate-systemic`: the same cause in 5 or more tests. Fix it once: a shared fixture, a lint rule at error on test files, or an ADR.
  One test only: no rule is needed.

**Never:** a runner retry (`retryTimes`, `retries`, `--reruns`), `.skip`, a longer sleep, `--forceExit` (find the open handle with
`--detectOpenHandles`), or "it passes 99% of the time".

## 5. Record and report

- Each run goes to `ai/test-runs/<YYYY-MM-DD-HHMMSS>.log` in `/run-tests`' format (command, exit code, scope, time, result per test).
  `/run-tests` reads its flake history there.
- `ai/audits/<YYYYMMDD>-flaky-hunt.md`: tests, causes, fixes. One line in `ai/dynamic/changelog.md`.

```
## /flaky-test-hunt: 2 flaky, 2 fixed
Runs: 20 (sees a 10% flake 88% of the time)   Runner: <name>, CI workers copied   Order: shuffled | NOT TESTED (<runner>)
orders.spec "creates order"  12/20 red. Cause: real clock in seedOrder(). Fix: frozen clock. Same cause: 4 found, 3 fixed, 1 explained.
cart.spec "applies discount"  1/20 red. Cause: refresh() not awaited (line 42). Fix: awaited. Same cause: 1 found, 1 fixed.
After: 0/50. Both causes are gone; the sample alone would say under 6% (95%).
Status: ROOT-CAUSED | PARTIAL (<n> fixed, <m> open, named) | SUPPRESSED-ONLY (cause not found: not fixed)
```
