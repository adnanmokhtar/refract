---
description: "Use when asked to audit, review or check a test suite before a release, a rewrite or a handover, or whether green tests can be trusted. Finds tests no runner collects or no CI job runs, masked failures, coverage settings that hide code, tests that cannot fail, flaky sources, and errors or refusals no test asserts. Read-only; ends GO / GO-UNVERIFIED / NO-GO. /test-fix closes the findings."
kind: command
pack: testing
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /test-audit [base-branch] [--whole-repo]

Find where a green suite would let a regression ship. **Read freely first, then ask this page's questions, then refute.** The page
holds every class; a detector skill opens only for a proof it does not give, or when asked for by name.

## 1. Scope and readers

- `--whole-repo`, or no diff against `origin/<base>`: every test, config, CI file and shipped file. A diff: the changed files
  and the tests that reach them, plus § 2 whole; first run `.claude/scripts/test-integrity.py` and `oracle-check.py` when
  installed (their rows are candidates), and `coverage-gap` § 1 when a coverage report exists.
- **About 60 source files or fewer: one reader, you.** No helper, no script. Open every file whole, once: tests, code, configs,
  scripts, CI.
- **First pass, before §§ 2 to 4:** while you read, write down everything that looks wrong to you, in tests, code, config or CI, each
  with its `path:line`. The questions below then add what that pass did not see. They never remove a note; only § 5 does.
- **Larger:** run the scripts of `suite-execution-scan`, `coverage-gap`, `assertion-strength-scan`, `flake-source-scan` and
  `test-double-scan` (`scripts/<skill>.sh <root>` in each skill's folder), money, auth, tenant and write paths first. Split
  the FILES, not the classes, among at most 4 helpers; each reads freely first, then asks this page's questions. You refute and
  merge.
- Read only. A probe runs in a scratch worktree and is removed. A comment ("covered by e2e") is a claim to check.

## 2. Does each test run, and can it turn the build red?

Glob every file that looks like one (`.test.`, `.spec.`, `_test`, `test_`, `*Test`, `*Tests`, `*IT`, any
test folder), every runner config, every test script (`package.json`, `Makefile`, `tox.ini`), every CI file. Then write:

| Test files | Config whose pattern matches them | Script that uses the config | CI job that runs the script | Does red fail the job? |
|---|---|---|---|---|

Every test-looking file gets a row. An empty cell is a finding.

- **Never collected.** Hold each file name against the pattern: a suffix or a folder it leaves out, one odd file among
  siblings that match. A right name can still be ignored: Go `Testfoo` (no capital after `Test`), a pytest class with
  `__init__`, a JUnit 4 `@Test` under Jupiter, a private test, `*IT` with no Failsafe. Safe: a helper with no case.
- **No CI job runs it.** Take each test script and config in turn and name its job; follow aliases and workspaces. Safe: a
  scheduled job with an owner. A gate (`describe.skip` behind a variable, a build tag) counts here when no job sets it.
- **Focus and skips.** `.only`, `fit`, a fixed `-t` or `-k` in CI: finding. **A skip is a finding only when its owner, its reason or
  its end is missing.** With all three it is safe, even when the date has passed. A platform skip with a reason is safe. `xfail`
  without `strict`: finding.
- **Masked failure.** `continue-on-error`, `|| true`, a pipe such as `| tee` with no `pipefail` (GitHub's plain `run:` has none),
  `--passWithNoTests`, `testFailureIgnore`, `ignoreFailures`, `--forceExit`, `-u` in the CI script.
- **Coverage that hides code.** Read every coverage key, and the mutation tool's list. An ignored or omitted folder that holds
  hand-written code; an include list that leaves files out; a tool that counts only imported files; a threshold at 0, or that
  no CI job ever checks; a pragma on a hand-written branch. Safe: generated code, an entry file. No floor declared: not a finding.
- **Retries** with no flaky gate, owner or end.

## 3. Each test file

- **Can it fail?** No assertion; only `toBeDefined`, `not.toThrow`, truthy; an assertion that never reaches its terminal call. Safe:
  existence is the behaviour, or another test pins the value.
- **Interaction only.** `toHaveBeenCalled` with no arguments where a result or saved state exists. Safe: the call is the outcome
  and its arguments are pinned.
- **Is the assertion reached?** Each `.resolves` / `.rejects`, async matcher or coroutine: is it awaited or returned? Each
  `expect` in a `catch`, callback, loop or `if`: what if that code never runs? A `catch` that swallows a failed assertion.
- **Where does the expected value come from?** The code under test, the same formula, or the mock's own return. Safe: a
  deliberate round-trip check. A large snapshot as the only check of logic.
- **Is the real code running?** The module under test mocked or stubbed; a double cast through `unknown` or a bare
  `MagicMock()` whose method the real one lacks; a third-party client, ORM or HTTP body written by hand; SQLite or an
  in-memory engine where production's differs on what the test claims. Safe: a typed double of a port the project owns.
- **What flips it?** The real clock, a zone, a fixture date that expires; an unseeded draw that reaches an assertion; a fixed
  sleep; a real host; state one test leaves for the next (module variable, `process.env`, a spy never restored); a promise,
  timer or handle that outlives the test; a fixed port or shared temp path; set order. In the browser: fixed waits, `force`,
  a check read once, CSS-chain selectors. Safe: a frozen clock, a seed, an opaque id nobody asserts.

## 4. Each shipped file

List, then name the test beside each. A name in a mock or in a passing-case test does not count.

- **Every thrown error, refusal, `catch` and early return** → the test that asserts its type, code or status. None: finding on that
  line. Most often skipped: write the list out.
- **Every guarded route** → a test with no token, the wrong role and another tenant, asserting the refusal. Safe: a sweep that
  asserts it over all routes. A hole in the guard itself: report it, and name the security pack's reviewers.
- **Every money, auth, tenant, webhook or retry-safety module** → a test that runs it for real. Mocked everywhere above it: finding.
- **Every limit and comparison** → a test on the boundary value itself.
- **Every outbound client** → a contract test, or its reply checked against a schema.
- **Code that knows it is tested:** a `NODE_ENV === 'test'` branch, a test's literal input special-cased, an equality that always
  answers true.
- A bug fix in the history with no test: finding when nothing fails on the old code.

## 5. Refute, then name every class

Try to kill each candidate: does another test, at any level, pin the same behaviour? Is it switched off by a config, a guard or the
runner's own version (Vitest 5 fails an un-awaited `.resolves`, Jest does not)? Is it a known safe shape
([`precedents/testing.md`](../../../snippets/precedents/testing.md))? With a shell, prove it: the code is broken and the test stays
green, a mutant survives (`mutation-probe`), the runner's list lacks the file
([`proof-oracles.md`](../../../snippets/proof-oracles.md) § Testing). On a large target a blocker or high row gets a second reader
([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Not settled: **Unconfirmed**, with the command that settles it.

Then go down §§ 2 to 4 and mark each class `found`, `looked, none`, `N/A (<reason>)` or `not run (<reason>)`. Cannot: go back and look. Last, settle each first-pass note: a finding, cleared with its reason, or Unconfirmed.

## 6. Report

**Every confirmed finding, never the top ones or a count. One line each, opening with its own `path:line`**, then what breaks
unseen, then the fix. The line is the wrong one: the uncollected test's first case, the script no job runs, the coverage key,
the `throw` nobody asserts. Two fixes are two lines. Each line stands alone: name the field or call, the value or moment that breaks it, and the harm; never "same", a bare label or a shortened path. Cleared code gets only a count.

- **Blocker:** the required job cannot fail; a money, auth or tenant suite never runs; a focus on the main branch; a
  guard proven unpinned. **High:** a test that cannot fail, or an unasserted error, on such a path. The rest: medium or low.
  Style: never.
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

With Write, save the same as `ai/audits/<YYYY-MM-DD>-tests.md`, each finding with its owner skill, its proof and its variant number, and
end it with `## What to do next`: MUST FIX, SHOULD FIX, OPTIONAL, each step with `path:line`, **Fix** and **Verify**, then `/test-fix`
([`review-action-plan.md`](../../../snippets/review-action-plan.md)). Change no test, config or code. On a re-audit, a finding is closed only when
its proof has flipped.
