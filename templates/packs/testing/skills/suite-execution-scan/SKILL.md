---
name: suite-execution-scan
description: Use when asked whether the tests really run, why a bug shipped with a green build, or to check test configs and CI before a release. Finds test files no runner collects, suites no CI job runs, focus and ownerless skips, a job that stays green on red, coverage settings that hide code, retries with no flaky gate.
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: suite-execution-scan

The fault: a test exists, was reviewed and reads as coverage, but it never runs, or its failure never turns the build red.

## Run

1. **Start from the files, not from the hits.** Glob every file that looks like a test, every runner config, every test script and
   every CI file. For each test file write: the config that matches it, the script that uses that config, the CI job that runs
   that script, and whether a red run fails that job. An empty cell is the finding. A small repo needs no more than this.
2. Larger: run `bash <this skill's base directory>/scripts/suite-execution-scan.sh <root>` (installed as
   `.claude/skills/suite-execution-scan/scripts/`). Group **N** feeds class **§ N**; group 0 is context; `NOT-RUN` was not
   searched. No Bash: Glob and Grep for the words each class names, and mark it `checked (manual)`.
3. Open one stack file per runner found: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md),
   [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md),
   [`rust`](references/rust.md). It holds the command that lists what the runner collects, the guards and the masking switches.
4. For each hit read the CI job: its command, `env:`, `if:`, path filters, shell and matrix.

The script reads configs as text. A pattern built by a function (a `COMPUTED` line), a workspace file or an alias (`pnpm --filter api test:e2e`) can
read as unclaimed or `NOT-IN-CI`: follow it before you report. The runner's own list is the authority.

**A finding** hides a test that claims shipped behaviour, holds in CI and not only on a laptop, and no guard or other job undoes it.

## Classes

Severity goes up to critical when the line sits on the required test job or hides a money, auth or tenant suite; down one when
another job runs the same tests.

### 1. Focus
Critical on the main branch. `it.only`, `fit`, `fdescribe`, `:focus`, or a CI command with a fixed `-t`, `-k`, `--grep`: everything else is
skipped. Check that it is a test call, not a function named `fit`. A missing guard (`forbidOnly`, `--forbid-only`, the lint rule
at error) alone is hardening.

### 2. Skips and gates
Medium; high on a money or auth path or when CI never opens the gate.
**A skip is a finding only when its owner, its reason or its end is missing.** With all three (`#812, owner @payments, remove by
<date>`) it is safe, even when the date has passed. A platform skip with a reason is safe.
A gate (`describe.skip` behind a variable, `skipIf`, a build tag) is a finding when every job that runs the file leaves it closed.
`xfail` without `strict` passes when the test starts to pass.
**2c** writes `gated-suites.tsv` (its path is printed; `GATES_TSV=<file>` picks it), one row per gate; other skills read it.
`ci_sets` says per job whether the variable is set; `*` only guesses that the job runs the file.

### 3. Never collected, never run
High; critical for a money, auth or tenant suite.
- **The pattern leaves it out:** a different suffix or folder than `testRegex`, `testMatch`, `include`, `testpaths` or `python_files`
  asks for. Look for the odd one among its siblings.
- **The runner ignores its shape:** Go `Testfoo`, a pytest class with `__init__`, a JUnit 4 import under Jupiter with no vintage engine, a
  private, static or non-void test, `*IT` with Surefire only (3d; read whether CI activates a Failsafe profile).
- **No job runs it:** a script or config no CI file reaches (3b). A scheduled job with an owner is enough.

Safe: a helper, base class or fixture that declares no case. Report on the file's first case, or on the script no job runs.

### 4. A job that stays green
Critical on the required test job, else medium. `continue-on-error`, `allow_failure`, `|| true`, `; exit 0`; a pipe (`| tee`) in a shell without
`pipefail` (GitHub's plain `run:` has none, `shell: bash` adds it: [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md));
`--passWithNoTests`, `testFailureIgnore`, `ignoreFailures`, `failOnRisky="false"`; `--forceExit`, which can pass a floating assertion
(only then a finding: `assertion-strength-scan` § 3). Safe: an advisory job with an owner and an end date. 4d-graph says which checks
are required; `OFFLINE` there means unknown, not "not required".

### 5. Coverage that hides code
Medium; high for changed or money code. Read every key of every coverage setting, not only the threshold:
- an ignored, omitted or excluded path that holds hand-written code;
- an include list that leaves files out, or a tool that by default counts only files a test imports;
- a threshold at 0, far under today's number, or that no CI command checks (the job never runs coverage);
- a pragma on a hand-written branch with no reason.

Safe: generated code, an entry file, platform code with a reason. No floor declared at all is a remark, not a finding.

### 6. Retries
Medium; high on payments or auth. `retryTimes`, `retries`, `--reruns`, `rerunFailingTestsCount` turn a flake green. Safe: scoped, owned, at
most 2, with the flaky gate on (`--fail-on-flaky-tests`, `failOnFlakeCount`). A job queue's `retries` is not this.

## Proof

- §§ 1 to 3: the runner's collected list, before and after (*Collection count*). After the fix the test is listed **and** fails when the
  code is broken.
- § 4: a canary branch with one failing test. It pushes, so ask first; without a yes the line itself is the proof.
- § 5: the file absent from the report, then present (*Coverage inventory*). § 6: the test fails with retries off (*Retry unmask*).

Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V61 to V65. Safe shapes:
[`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 25 to 33. Never fix by deleting a test, adding a skip or raising a retry.

## Not here

A skip, floor or CI step changed by this diff → `test-integrity.py`. Whether the test can fail → `assertion-strength-scan`.
Why it flakes → `flake-source-scan`. A lint rule switched off inside a test → `suppression-scan` (code-quality pack; not
installed: list it under § 4). CI speed, cache and secrets → `@ci-reviewer` (devops pack).

## Output

```
suite-execution-scan: jest 30 (3 configs), pytest 9; CI: .github/workflows/ci.yml
1. web/package.json:15  "test:flows"                                  [report-with-fix]  high
   § 3 no CI job runs it: 6 files on orders and auth. Fix: a job that runs it, plus forbidOnly.
Verification: 9 candidates, 1 finding, 1 unconfirmed, 7 cleared
Class coverage: § 1 checked (0) · § 2 checked (4 → 0) · § 3 checked (3 → 1) · § 4 checked · § 5 checked · § 6 N/A (no retries)
```

`[report-with-fix]`: line, tests hidden and CI job all traced. `[report-flagged]`: one link unproven, named with the command that settles
it. All six classes are printed: `checked (hits → findings)`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A high row is confirmed
by a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass yourself and tag it `self-verified`.
