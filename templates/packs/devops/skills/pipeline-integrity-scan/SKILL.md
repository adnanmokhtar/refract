---
name: pipeline-integrity-scan
description: "Use when asked to review or check a CI pipeline, a workflow file, or why a broken build merged or deployed. Finds gates that cannot fail, exit codes lost in a pipe, required checks satisfied by a skip, deploys that run after failed tests. GitHub, GitLab, CircleCI, Bitbucket, Azure, Jenkins."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: pipeline-integrity-scan

A pipeline promises that a red build stops. The promise breaks while everything stays green, and no linter sees it, because it is a join between a step, its job, and what waits for that job.

A candidate is a finding when three things hold: **the gate matters** (its job is required to merge, or a deploy or publish waits for it, or it is that deploy), **the platform really behaves that way** (name the row in [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md)), and **nothing else catches it** (an aggregator that fails on every result but success, a later check, the same gate in another required job). If you cannot read which checks are required, write `UNREADABLE` and keep the row open.

## Run it

`bash scripts/pipeline-integrity-scan.sh <root>` from this skill's folder. `0a` CI files by platform, `0b` the job graph, `1a`-`8` hits by class, then the security fallback. For each GitHub hit in 1 and 2: `python3 <ci-graph.py> . --job-of=<file:line> --shell-of=<file:line>` names the job and whether its shell has `pipefail`. Once per run: `--deploy-ancestors`, and `--required --online` with a token or `--contexts=<a,b>` from a saved list. Exit 2 is NOT-RUN.

Without Bash: read every CI file and every script a step runs, whole, and ask every question below. For each job write down: what it checks, who needs it, what happens to them when it fails.

| Platform | Shell | Skips and tolerance |
|---|---|---|
| GitHub | `run:` is `bash -e` with **no** pipefail; `shell: bash` adds it | a skipped job counts as success; a path-filtered workflow never reports |
| GitLab | pipefail on in the bash runner (check) | `when: manual` allows failure by default; `rules:changes` is true outside a push |
| CircleCI | pipefail on | a job with no `requires:` starts at once |
| Bitbucket | no pipefail | `after-script` never fails the step |
| Azure | a multi-line script returns its **last** command | `continueOnError`, `condition: always()`, `dependsOn: []` |
| Jenkins | `sh -xe`, no pipefail | `catchError(buildResult: 'SUCCESS')`, `returnStatus: true`, `propagate: false`, `post { always }` |

## Classes

### 1. A gate that cannot fail
A scan with `exit-code: 0`, `--soft-fail` or no fail flag; `continue-on-error`, `allow_failure`, `|| true`, `set +e` on a scan, build, smoke, migration check or publish. Look inside the script the step calls. Fine: cleanup, a leg declared experimental, a report step beside a real gate. A masked test job is `suite-execution-scan`'s, a masked lint `suppression-scan`'s, accessibility `a11y-scan`'s: without those packs report it here. V209. High, critical when required or before a deploy.

### 2. An exit code the shell loses
`build | tee log` with no pipefail; a multi-line Azure script; a script with no `set -e` whose last line is an `echo`. Fine: `PIPESTATUS` is checked, `grep -q` as a condition. V210. High on a gate.

### 3. A required check that is skipped or never reports
Path or branch filters on the workflow that holds a required job; a job `if:` on the actor, a label or a draft; no `merge_group` with a merge queue; an aggregator that tests `!= 'failure'` (a cancelled job passes) or has no `if: always()`; two jobs with one name; a required name after one matrix leg. V211. Critical.

### 4. A deploy or publish not held by the tests
`if: always()` or `!cancelled()` on the deploy; no `needs`, or `needs` on the build alone; `needs: []` in GitLab; `dependsOn: []` in Azure; `post { always }` in Jenkins; `workflow_run` with no check of `conclusion`. Fine: per-PR previews; a hotfix that runs the tests itself. V212. Critical.

### 5. Any branch can ship
A free-text `ref` input checked out and deployed; a deploy workflow on every branch. Fine: a fixed `choice`; a check that the commit is on the default branch; an environment that limits branches. V215. High.

### 6. No time limit
A job with no `timeout-minutes` (360 minutes by default), a deploy wait with no `--timeout`. A job that only calls a reusable workflow cannot set one. V213. Medium.

### 7. The matrix hides something
An `exclude` that drops the version `.nvmrc`, `engines` or `requires-python` names; a matrix from `fromJSON` that can be empty, which skips the job and passes. V214. Medium.

### 8. A schedule that is dead or races
A nightly backup check or security job disabled after 60 days without activity, or two schedules writing one target. Needs a settings read. V216. Low to medium, high when it is the only check of a backup.

## Security fallback lane

Runs only when neither `ci-security-scan` nor `iac-scan` is installed, on GitHub only: untrusted input in `run:`, wide permissions, privileged triggers with untrusted code, unpinned containers and actions. Every row is tagged `security-class (owner pack not installed)`.

## Prove it

Seed `exit 1` as the gate's first line in a sandbox repository the user names: every required check and every deploy behind it must end red. The shell in one line: `bash -e -c 'false | tee /dev/null'` exits 0. Oracles: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps, V209 to V216. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 7 to § 16, § 41, § 43, § 44.

A critical or high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). No fix may add a mask, a path filter or a retry to a gate, or rename a required check. Never seed a failure on the user's own branches.

## Output

```
<file:line>  critical  §4 deploy not held  <job, what it feeds, platform row, what happens>. Fix: <the change>. Proof: <graph row | V212 result>
unconfirmed: <file:line>  <what could not be read, and the command>
§1 2 found · §2 none · §3 UNREADABLE · … · §8 no schedule · routed: <n> · not run: <lane, why>
```
