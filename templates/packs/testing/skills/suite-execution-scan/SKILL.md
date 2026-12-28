---
name: suite-execution-scan
description: "Checks whether the tests really run and can turn CI red: files no runner collects, suites no job runs, focus and ownerless skips, masked failures, coverage settings that hide code, retries. For a bug that shipped with a green build."
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: suite-execution-scan

A test exists and reads as coverage, but it never runs, or its failure never turns the build red.

**Start from the files, not from the hits.** For every file that looks like a test write four things: the config that matches it, the script that uses that config, the CI job that runs that script, whether red fails that job. An empty cell is the finding. A small repo needs no more.

Larger: `bash <this skill's base directory>/scripts/suite-execution-scan.sh <root>`; group **N** feeds **§ N**, group 0 is context, `NOT-RUN` was not searched. It reads configs as text: a computed pattern (a `COMPUTED` line), a workspace file or an alias (`pnpm --filter api test:e2e`) can read as unclaimed or `NOT-IN-CI`, so follow it first. The runner's own list is the authority. No Bash: search by hand, `checked (manual)`.

Per runner, the list command, guards and masks: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md), [`rust`](references/rust.md).

**A finding** hides a test that claims shipped behaviour, holds in CI and not only on a laptop (read the job's `env:`, `if:`, path filters, shell, matrix), and no guard or other job undoes it.

## Classes (the number is the §)

Critical on the required test job or over a money, auth or tenant suite; one down when another job runs the same tests.

1. **Focus** (critical on the main branch), or a fixed `-t`, `-k`, `--grep` in the CI command. A function may just be named `fit`. Only a missing guard (`forbidOnly`, the lint rule at error): hardening.
2. **Skips and gates** (medium; high on money or auth, or when CI never opens the gate). **A skip is a finding only when its owner, its reason or its end is missing.** With all three (`#812, owner @payments, remove by <date>`) it is safe, even past the date; so is a platform skip with a reason. A gate (`describe.skip` behind a variable, `skipIf`, a build tag) is a finding when every job that runs the file leaves it closed. `xfail` without `strict` passes when the test starts to pass.
   **2c** writes `gated-suites.tsv` (path printed; `GATES_TSV=<file>` picks it), one row per gate; other skills read it. `ci_sets` says per job whether the variable is set; `*` only guesses that the job runs the file.
3. **Never collected, never run** (high).
   - The pattern leaves it out: look for the odd name or folder among its siblings.
   - The runner ignores its shape: Go `Testfoo`, a pytest class with `__init__`, a JUnit 4 import under Jupiter with no vintage engine, a private, static or non-void test, `*IT` with Surefire only (3d; does CI activate a Failsafe profile?).
   - No job runs it: a script or config no CI file reaches (3b). Safe: a scheduled job with an owner.

   Safe: a helper or base class with no case. Report on the file's first case, or on the script no job runs.
4. **A job that stays green** (critical on the required job, else medium): `continue-on-error`, `|| true`, `--passWithNoTests`, `testFailureIgnore`; a pipe (`| tee`) with no `pipefail` (GitHub's plain `run:` has none, `shell: bash` adds it: [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md)); `--forceExit`, only when it can pass a floating assertion (`assertion-strength-scan` § 3). Safe: an advisory job with an owner and an end. 4d-graph says which checks are required; `OFFLINE` there means unknown, not "not required".
5. **Coverage that hides code** (medium; high for changed or money code). Read every key, not only the threshold: an ignored path with hand-written code; an include list that leaves files out, or a tool that counts only imported files; a threshold at 0, far under today's number, or checked by no CI command; a pragma with no reason. Safe: generated code, an entry file. No floor at all: a remark, not a finding.
6. **Retries** (medium; high on payments or auth). Safe: scoped, owned, at most 2, with the flaky gate on. A job queue's `retries` is not this.

## Proof

- §§ 1 to 3: the runner's list, before and after. Fixed when the test is listed **and** fails with the code broken.
- § 4: a canary branch with one failing test. It pushes, so ask first; without a yes the line itself is the proof.
- § 5: the file absent from the report, then present. § 6: red with retries off.

Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V61 to V65. Safe shapes: [`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 25 to 33. Never fix by deleting a test, adding a skip or raising a retry.

A skip, floor or CI step changed by this diff → `test-integrity.py`. A lint rule switched off inside a test → `suppression-scan` (code-quality pack; not installed: list it under § 4). CI speed, cache and secrets → `@ci-reviewer` (devops pack).

## Output

```
suite-execution-scan: jest 30 (3 configs), pytest 9; CI: .github/workflows/ci.yml
1. web/package.json:15  "test:flows"                                  [report-with-fix]  high
   § 3 no CI job runs it: 6 files on orders and auth. Fix: a job that runs it, plus forbidOnly.
Verification: 9 candidates, 1 finding, 1 unconfirmed, 7 cleared
Class coverage: § 1 checked (0) · § 2 checked (4 → 0) · § 3 checked (3 → 1) · … · § 6 N/A (no retries)
```

`[report-flagged]`: one link unproven, named with the command that settles it. All six classes are printed: `checked (hits → findings)`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and tag it `self-verified`.
