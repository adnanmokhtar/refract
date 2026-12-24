# Proof oracles: testing, tests that never run or never turn CI red

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

The question is whether the suite stays green while something is wrong. Probe on a scratch branch or worktree, never commit the probe, and prove the restore with `git diff --exit-code` on the probed files. A fix never weakens an assertion, raises a timeout or skips a test to get green. Settled questions: [`../precedents/testing.md`](../precedents/testing.md).

## Oracles

- **Strictness switch** (V54, V57, V61): A runner flag that refuses the class fails the run before the fix and passes after
- **Repeat-run bound** (V65, V67–V69 fallback): No failure in N runs states `p < 3/N` at 95%, never "not flaky"

## Strictness switches

| Runner | Switch | Refuses |
|---|---|---|
| Jest / Vitest | a setup file (`setupFilesAfterEnv` / `setupFiles`) with `beforeEach(() => { expect.hasAssertions(); })` | assertion-free cases and never-called callbacks: **not** a try/catch-swallowed `expect`, which still counts as a call (Jest 30.5.2, Vitest 5.0.3) |
| pytest | `-W error::pytest.PytestUnraisableExceptionWarning -W error::pytest.PytestCollectionWarning -o xfail_strict=true` | `assert coro()` and un-awaited calls; `Test*` classes with `__init__`; a passing non-strict `xfail` |
| pytest helpers | `PYTHONOPTIMIZE=1 pytest` | assert-based helpers outside test modules, which pass when stripped |
| PHPUnit | `--fail-on-risky --fail-on-empty-test-suite` | assertion-free tests; an empty run |
| Mocha / Playwright | `--forbid-only --forbid-pending` · `forbidOnly: !!process.env.CI` · `--fail-on-flaky-tests` | focus; pending; retried flakes |
| Lint on test files | `npx eslint --no-warn-ignored --max-warnings 0 "**/*.{test,spec}.{js,jsx,ts,tsx}"` · `ruff check --select PT,B011,B015,B017,F631,PGH005 <test files>` | WARN-level rules that otherwise read clean |

A switch is the proof when the run fails with it and passes without it; it is also the guard the
fix leaves behind (V61).

## Collection count

```bash
rg --files -g '*.{test,spec}.{js,jsx,ts,tsx,mjs,cjs}' -g '**/__tests__/**' -g '!**/node_modules/**' . | sed 's#^\./##' | sort > looks.txt
npx jest --listTests --config <cfg> | sed "s#^$PWD/##" | sort > collected.txt   # npx vitest list --filesOnly
#   pytest --collect-only -q | sed -n '/::/p' | cut -d: -f1 | sort -u · go test -list '.*' ./... · rspec --dry-run --format json
#   phpunit --list-tests · dotnet test --list-tests · cargo test -- --list
comm -23 looks.txt collected.txt                                                 # looks like a test, never collected
```

Widen `looks.txt` to every pattern any runner config names, and union the collected lists of every
config and project before the `comm`. A suite some config collects but no CI job invokes is the
same class one level up: list the test scripts and configs, then the CI steps that call them.
Base-vs-head: the same list on the merge base and on head; a shorter list with no deleted test file
is a weakened gate. Confirm the Go, RSpec, PHPUnit, .NET and Rust commands on the repo's
toolchain. A fix passes when the test is listed **and** fails under break the SUT.

## CI canary

On a throwaway branch, add one failing test (`it('canary', () => expect(1).toBe(2))`,
`def test_canary(): assert False`, `t.Fatal("canary")`) in a file and directory the job's glob
collects, push, and read the job's conclusion **and its log**: a masked job prints the failure and
exits 0. Red: the job blocks. Green: masked (`continue-on-error`, `|| true`, a pipe without
`pipefail`, a path filter, a skipped job). Delete the branch afterwards. Whether the job is a
required check lives in the host (`gh api repos/<owner>/<repo>/branches/<branch>/protection` with
admin rights); without that, the required-check half stays Unconfirmed. Where pushing is not
allowed, the masking line and the job it sits in pass gate 6 as a static fact, and the canary is
the settling probe.

## Coverage inventory

```bash
comm -23 <(rg --files -g '*.{ts,tsx,js}' -g '!**/*.{test,spec}.*' src | sort) \
         <(grep '^SF:' coverage/lcov.info | cut -c4- | sed "s#^$PWD/##" | sort)       # shipped files missing from the report
```

diff-cover skips a changed file that has no data in the report, so diff coverage reads 100% for a
file no test imports, and Vitest and c8 include only imported files unless `coverage.include` is set
(diff-cover 10.6.0 source, Vitest 5.0.3). For a pragma or an exclusion, remove it in a scratch copy,
re-run coverage and show the hit counts it hid; mutmut's `mutate_only_covered_lines` also skips
`# pragma: no cover` lines, so one pragma takes a line out of both oracles.

## Retry unmask

Run the retried test with retries off, N times, and read the flaky markers the runner writes:
`npx playwright test <f> --repeat-each=50 --retries=0 --fail-on-flaky-tests` ·
`for i in $(seq 50); do npx vitest run <f> --retry=0 || break; done` · `jest.retryTimes` removed in a scratch copy, then the
file run N times · `pytest -p no:rerunfailures --count=50 <id>` (pytest-repeat) ·
`mvn -Dtest=<T> -Dsurefire.rerunFailingTestsCount=0 test` in a loop, or
`-Dsurefire.failOnFlakeCount=1` · Gradle `failOnPassedAfterRetry = true` ·
`cargo nextest run --retries 0` or `--flaky-result fail`. Reports: Surefire `<flakyFailure>` /
`<flakyError>`, Playwright JSON `"status": "flaky"`, nextest `TRY n PASS`.

## Seeded violation

Remove the guard, predicate or error branch the claim names on a scratch branch: the auth guard on
a route, the tenant predicate in a query, the `catch` that maps an error: run the whole suite, and
restore. A green suite proves nothing pins it (QG-3). The fix's new negative test (wrong user,
wrong role, other tenant, expired token; the injected dependency failure on an error path) must go
red under the same removal. It is `tdd-orchestrator`'s RED-UNOBSERVABLE mechanic applied to a suite
that already exists.

## Class variants

### V61. Focused, skipped or non-strict: static fact, strictness switch

- `.only`, `fit`, `fdescribe`, `focus: true`, `:focus`, a hard-coded `--grep` / `-t` / `-k` / `-run` in the CI command
- `.skip`, `xit`, `xdescribe`, `@Disabled`, `@Ignore`, `[Fact(Skip = …)]`, `#[ignore]`, an unconditional `t.Skip()`, a module-level `pytestmark = pytest.mark.skip`, `markTestSkipped`; a non-strict `xfail`; a suite gated on a variable or capability the CI job never provides
- the fix also leaves the runtime guard (`forbidOnly`, `--forbid-only`, `xfail_strict`, an error-level lint rule in CI)

### V62. Never collected, never run: collection count

- **Proof**: The test id is absent from the runner's collected list before the fix and present after; a base-vs-head list that shrinks with no deleted test file is a weakened gate
- outside every config's glob, regex or roots; an ignore pattern; a name, visibility, signature, `static` or non-void method; JUnit 4 `@Test` under Jupiter without the vintage engine; `*IT` under Surefire only; a Mocha nested `it` or a non-recursive spec glob; a pytest class with `__init__`; a function or file outside `python_functions` / `python_files`; a build tag no job passes; a Rust file outside the `mod` tree; PHPUnit docblock `@test` on 12+; a non-public xUnit method; MSTest without `[TestClass]`
- a configured suite, a second config, a Playwright or Storybook project, a fuzz runner, that no CI job invokes
- proof: the collected list is complete **and** each re-collected test fails under break the SUT

### V63. CI masking and gate weakening: CI canary, the gate at the old and the new value

- **Proof**: A deliberately failing test on a throwaway branch turns the CI job red; green means the job masks failure
- `continue-on-error`, `allow_failure`, `|| true`, `; exit 0`, a pipe without `pipefail`, `--passWithNoTests`, `-DskipTests`, `testFailureIgnore`, `ignoreFailures`, `--do-not-fail-on-*`, `failOnRisky="false"`, `-p no:warnings`, `--forceExit` on Jest, `PYTHONOPTIMIZE` in the test environment, a path filter or `if:` that skips the test job, shards that do not cover the matrix, a test job missing from the required checks
- in a diff: a threshold lowered or removed, ignore globs widened, `forbidOnly` or `xfail_strict` removed, retries added

### V64. Coverage that hides code: coverage inventory

- **Proof**: The source file is present in the coverage report, and the lines a pragma or exclusion hid show their hit counts
- `coveragePathIgnorePatterns`, `collectCoverageFrom` negations, `omit` / `exclude` reaching shipped source, `sonar.coverage.exclusions`, Codecov `informational: true`, `diff-cover --minimum-change`, a floor of 0, a coverage `include` left at imported files only
- pragmas on hand-written code: `istanbul` / `v8` / `c8 ignore`, `# pragma: no cover`, `:nocov:`, `@Generated` on non-generated code, `[ExcludeFromCodeCoverage]`, `#[coverage(off)]`, `@codeCoverageIgnore`, `coverage:ignore-*`, Stryker, mutmut and cargo-mutants skip markers
- a changed or new file absent from the report

### V65. Retry masking: retry unmask

- **Proof**: The retried test, run N times with retries off, fails k of N; the runner's report marks it flaky
- config-level (`retries`, `retry`, `rerunFailingTestsCount`, test-retry `maxRetries`, nextest `retries`), marker-level (`jest.retryTimes`, `this.retries`, `@pytest.mark.flaky`, `@RetryingTest`, `[Retry]`, rspec-retry `retry:`), CI-level (`--reruns`, `gotestsum --rerun-fails`, a retry action around the test step)
- each without its flaky gate (`--fail-on-flaky-tests`, `failOnPassedAfterRetry = true`, `failOnFlakeCount ≥ 1`, `--flaky-result fail`), an owner or an expiry
