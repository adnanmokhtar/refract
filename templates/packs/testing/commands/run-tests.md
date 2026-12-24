---
description: Run the project's tests (what the changed files reach, a path, one feature, or all on the person's word) with the project's own runner, and report what the runner printed. Never writes or fixes a test. Called by other commands to verify a step.
kind: command
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /run-tests [<scope>]

Runs the suite. Says nothing about whether the tests are good: that is `/test-audit` or `@test-reviewer`.

## Scope

| Ask | Runs |
|---|---|
| none, or `--since=<commit>` | what the changed files reach since the branch base; with `.claude/testing.json`, its `stage2` |
| a path or module | the tests under it |
| `--feature=<id>` | the tests of one ledger row (`parity_test:`, or `scope:` for align) |
| `--all` | the whole suite (`full` in `testing.json`), **only when the person asked for it**, never a caller's default |

Flags: `--coverage`, `--watch` (not in CI), `--bail`, `--shard=<i>/<n>`, `--update-snapshots` (only when the change was meant). Levels:
[`test-level.md`](../../../snippets/test-level.md).

## Run

1. **Find the runner:** `_extracted-codebase.md § Tests`, else the manifest (`package.json` scripts, `pyproject.toml`, `tox.ini`, `go.mod`,
   `Cargo.toml`, `Gemfile`, `pom.xml`, `build.gradle`, `composer.json`), and the CI file for the exact call. Several runners: run each.
2. **Use the project's own command** (`pnpm test`, not a bare `vitest`).
3. No runner found: stop, list the manifests read, name `/setup-project --refine`. Not installed: stop, give the install line. No
   coverage tool: run without it and say so.
4. Change no code.

## Report

**Every number is copied from the runner's output or the run log.** Not printed anywhere: the row says `not computed`. The exit code
decides; no exit code seen is `NOT-RUN`.

```
/run-tests <scope>
Command:  <exactly what ran>      Exit code: <n>      Time: <start to exit>
Result:   PASS | FAIL | PARTIAL | NOT-RUN
Tests / passed / failed / skipped:  <as the runner printed them>
Coverage: <n>%, change from <recorded run> | no earlier record | not computed
Flakes:   <n> over <N> runs in ai/test-runs/ | not computed (one run)
Failures: <path>:<line> "<test>": <the runner's own message>
Next:     /fix-bug "<behaviour>" --evidence=<test:line>
```

- `PASS`: exit 0 on this scope. The suite that ran is green; it does not say the code is right.
- `PARTIAL`: a shard, a bail, or files the runner could not load; name what did not run.
- `NOT-RUN`: could not start, or timed out. Never shown as a pass. Name what stopped it; a timeout: suggest a smaller scope or a shard.

A caller command gets the result and the exit code, not prose.

## Record

Append the run to `ai/test-runs/<YYYY-MM-DD-HHMMSS>.log`: command, exit code, scope, time, coverage, result per test.
`/flaky-test-hunt` writes the same format. With two or more runs of the same scope in the log, also say, citing the runs: a test that failed in 3 or
more otherwise green runs (`/flaky-test-hunt`), coverage under the project's own floor, time growing from run to run. Fewer: `insufficient history`.
