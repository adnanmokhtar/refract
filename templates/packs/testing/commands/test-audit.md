---
description: "Checks a test suite before a release, a rewrite or a handover: tests nothing runs, masked failures, tests that cannot fail, flaky sources, errors and refusals no test asserts. Findings by line, then GO or NO-GO. Read-only; /test-fix closes them."
kind: command
pack: testing
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /test-audit [base-branch] [--whole-repo]

Find where a green suite would let a regression ship. Change no test, config or code; a probe runs in a scratch worktree and is removed. A comment ("covered by e2e") is a claim to check.

## 1. Scope and readers

- `--whole-repo`, or no diff against `origin/<base>`: every test, config, CI file and shipped file. A diff: the changed files and the tests that reach them, plus § 2 whole; first `.claude/scripts/test-integrity.py` and `oracle-check.py` when installed (their rows are candidates), and `coverage-gap` § 1 when a coverage report exists.
- **About 60 source files or fewer: one reader, you.** No helper, no script. Every file whole, once: tests, code, configs, scripts, CI.
- **Larger:** the scripts of `suite-execution-scan`, `coverage-gap`, `assertion-strength-scan`, `flake-source-scan` and `test-double-scan` first (`scripts/<skill>.sh <root>` in each skill's folder), money, auth, tenant and write paths first. Split the FILES, not the classes, among at most 4 helpers, each with this page's questions; you refute and merge.
- **While you read, write down everything that looks wrong,** each with its `path:line`, before the questions. They add what that pass did not see and never remove a note; only § 5 does.
- A detector's page opens only for a proof this page does not give, or when asked for by name.

## 2. Does each test run, and can it turn the build red?

List every file that looks like a test, every runner config, every test script (`package.json`, `Makefile`, `tox.ini`), every CI file. Then write, a row per test file:

| Test files | Config whose pattern matches them | Script that uses the config | CI job that runs the script | Does red fail the job? |
|---|---|---|---|---|

An empty cell is a finding.

- **Never collected.** One odd suffix or folder among siblings that match. A right name can still be ignored: Go `Testfoo`, a pytest class with `__init__`, a JUnit 4 `@Test` under Jupiter, a private test, `*IT` with no Failsafe. Safe: a helper with no case.
- **No CI job runs it.** Name the job of each script and config; follow aliases and workspaces. A gate (`describe.skip` behind a variable, a build tag) counts when no job sets it. Safe: a scheduled job with an owner.
- **Focus and skips.** `.only`, or a fixed `-t` or `-k` in CI. **A skip is a finding only when its owner, its reason or its end is missing.** With all three it is safe, even when the date has passed; so is a platform skip with a reason. `xfail` without `strict`: finding.
- **Masked failure.** `continue-on-error`, `|| true`, a pipe such as `| tee` with no `pipefail` (GitHub's plain `run:` has none), `--passWithNoTests`, `testFailureIgnore`, `--forceExit`, `-u` in the CI script.
- **Coverage that hides code.** Read every coverage key, and the mutation tool's list: an ignored folder that holds hand-written code; an include list that leaves files out; a tool that counts only imported files; a threshold at 0, or that no CI job checks; a pragma on a hand-written branch. Safe: generated code, an entry file. No floor declared: not a finding.
- **Retries** with no flaky gate, owner or end.

## 3. Each test file

- **Can it fail?** No assertion, or one a wrong value of the right type would pass; one that never reaches its terminal call. Safe: existence is the behaviour, or another test pins the value.
- **Interaction only,** where a result or saved state exists. Safe: the call is the outcome and its arguments are pinned.
- **Is the assertion reached?** Each `.resolves`, `.rejects`, async matcher or coroutine: awaited or returned? Each `expect` in a `catch`, callback, loop or `if`: what if that code never runs? A `catch` that swallows a failed assertion.
- **Where does the expected value come from?** The code under test, the same formula, the mock's own return. Safe: a deliberate round trip. A large snapshot as the only check of logic.
- **Is the real code running?** The module under test mocked; a double cast through `unknown` or a bare `MagicMock()` whose method the real one lacks; a third-party client, ORM or HTTP body written by hand; an engine that differs from production's on what the test claims. Safe: a typed double of a port the project owns.
- **What flips it?** The real clock, a zone, a fixture date that expires; an unseeded draw that reaches an assertion; a fixed sleep; a real host; state one test leaves for the next (module variable, `process.env`, a spy never restored); a promise or timer that outlives the test; a fixed port or temp path; set order. In the browser: fixed waits, `force`, a check read once, CSS-chain selectors. Safe: a frozen clock, a seed, an opaque id nobody asserts.

## 4. Each shipped file

List, then name the test beside each. A name in a mock or in a passing-case test does not count.

- **Every thrown error, refusal, `catch` and early return** → the test that asserts its type, code or status. None: finding on that line. Most often skipped: write the list out.
- **Every guarded route** → a test with no token, the wrong role and another tenant, asserting the refusal. Safe: a sweep that asserts it over all routes. A hole in the guard itself: report it, and name the security pack's reviewers.
- **Every money, auth, tenant, webhook or retry-safety module** → a test that runs it for real, not mocked everywhere above it.
- **Every limit and comparison** → a test on the boundary value itself.
- **Every outbound client** → a contract test, or its reply checked against a schema.
- **Code that knows it is tested:** a `NODE_ENV === 'test'` branch, a test's literal input special-cased, an equality that always answers true.
- **A bug fix in the history** → a test that fails on the old code.

## 5. Refute, then name every class

Try to kill each candidate: does another test, at any level, pin the same behaviour? Does a config, a guard or the runner's own version switch it off (Vitest 5 fails an un-awaited `.resolves`, Jest does not)? Is it a known safe shape ([`precedents/testing.md`](../../../snippets/precedents/testing.md))? With a shell, prove it: the code broken and the test green, a surviving mutant (`mutation-probe`), the runner's list without the file ([`proof-oracles.md`](../../../snippets/proof-oracles.md) § Testing). On a large target a blocker or high row gets a second reader ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Not settled: **Unconfirmed**, with the command that settles it.

Then mark each class of §§ 2 to 4 `found`, `looked, none`, `N/A (<reason>)` or `not run (<reason>)`. Cannot: go back and look. Last, settle each first-pass note.

## 6. Report

**Every confirmed finding, never the top ones or a count. One line each, opening with its own `path:line`**, then what breaks unseen, then the fix. The line is the wrong one: the uncollected test's first case, the script no job runs, the coverage key, the `throw` nobody asserts. Two fixes are two lines. Each line stands alone: the field or call, the value or moment that breaks it, the harm; never "same", a bare label or a shortened path. Cleared code gets only a count.

- **Blocker:** the required job cannot fail; a money, auth or tenant suite never runs; a focus on the main branch; a guard proven unpinned. **High:** a test that cannot fail, or an unasserted error, on such a path. The rest: medium or low. Style: never.
- **NO-GO:** a blocker or high finding. **GO-UNVERIFIED (n):** none, but n high candidates or classes are open; name them. **GO:** neither.
- Never print a coverage, mutation or flake number that no tool gave, and never "stable": say `k of N`.

```
## /test-audit: NO-GO (1 blocker, 1 high)   whole repo   jest 30, pytest 9
BLOCKER ci/test.yml:31  the integration job has continue-on-error, so a red run merges. Fix: remove it.
HIGH    src/pay/limits.ts:41  OverLimitError is thrown and no test asserts it. Fix: send LIMIT + 1, expect the error.
UNCONFIRMED ci/test.yml:44  --forceExit may hide an open handle. Settle: --detectOpenHandles.
Anything else wrong that no question named: <path:line, what, fix> | none
Verification: 9 candidates, 2 findings, 1 unconfirmed, 6 cleared
Classes: collected found · CI job looked, none · … (every class of §§ 2 to 4)
```

With Write, save the same as `ai/audits/<YYYY-MM-DD>-tests.md`, each finding with its owner skill, its proof and its variant number, and end it with `## What to do next`: MUST FIX, SHOULD FIX, OPTIONAL, each step with `path:line`, **Fix** and **Verify**, then `/test-fix` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). On a re-audit, a finding is closed only when its proof has flipped.
