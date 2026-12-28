---
name: pipeline-integrity-scan
description: "Checks a CI pipeline, or why a broken build merged or deployed: gates that cannot fail, exit codes lost in a pipe, required checks satisfied by a skip, deploys after failed tests. Any platform. Not attacker paths (ci-security-scan)."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: pipeline-integrity-scan

Find where a red build stays green. No linter sees it: it is a join between a step, its job, and what waits for that job. Read-only.

A finding holds three things: **the gate matters** (required to merge, or a deploy or publish waits on it, or it is that deploy), **the platform really behaves that way** (the row in [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md)), **nothing else catches it** (an aggregator that fails on everything but success, the same gate in another required job). Required checks you cannot read: `UNREADABLE`, and the row stays open.

**About 40 files or fewer: read every CI file and every script a step runs, whole; for each job write down what it checks, who needs it, and what happens to them when it fails.** Larger: `bash <this skill's folder>/scripts/pipeline-integrity-scan.sh <root>`; the group number is the class, `0b` is the job graph. For each GitHub hit in 1 and 2: `python3 <ci-graph.py> . --job-of=<file:line> --shell-of=<file:line>`. Once per run: `--deploy-ancestors`, and `--required --online` with a token or `--contexts=<a,b>` from a saved list. Exit 2 is NOT-RUN.

| Platform | Shell | Skips and tolerance |
|---|---|---|
| GitHub | `run:` is `bash -e` with **no** pipefail; `shell: bash` adds it | a skipped job counts as success; a path-filtered workflow never reports |
| GitLab | pipefail on in the bash runner (check) | `when: manual` allows failure by default; `rules:changes` is true outside a push |
| CircleCI | pipefail on | a job with no `requires:` starts at once |
| Bitbucket | no pipefail | `after-script` never fails the step |
| Azure | a multi-line script returns its **last** command | `continueOnError`, `condition: always()`, `dependsOn: []` |
| Jenkins | `sh -xe`, no pipefail | `catchError(buildResult: 'SUCCESS')`, `returnStatus: true`, `propagate: false`, `post { always }` |

## Classes (the number is the §)

1. **A gate that cannot fail** (high; critical when required or before a deploy): a scan with `exit-code: 0`, `--soft-fail` or no fail flag; a mask on a scan, build, smoke, migration check or publish. Look inside the script the step calls. Safe: cleanup, a declared experimental leg, a report step beside a real gate. Masked tests are `suite-execution-scan`'s, lint `suppression-scan`'s, accessibility `a11y-scan`'s; without those packs report it here. V209.
2. **An exit code the shell loses** (high on a gate): `build | tee log`, a multi-line Azure script, a script with no `set -e` whose last line is an `echo`. V210.
3. **A required check that is skipped or never reports** (critical). Path or branch filters on the workflow of a required job; a job `if:` on the actor, a label or a draft; no `merge_group` with a merge queue; an aggregator that tests `!= 'failure'` (a cancelled job passes) or lacks `if: always()`; two jobs with one name; a required name after one matrix leg. V211.
4. **A deploy or publish not held by the tests** (critical). `always()` or `!cancelled()` on it; `needs` on the build alone or none; `workflow_run` with no check of `conclusion`. Safe: per-PR previews; a hotfix that runs the tests itself. V212.
5. **Any branch can ship** (high): a free-text `ref` checked out and deployed, a deploy on every branch. Safe: a fixed `choice`, an ancestry check, an environment that limits branches. V215.
6. **No time limit** (medium): the job default is 360 minutes; a deploy wait with no `--timeout`. A job that only calls a reusable workflow cannot set one. V213.
7. **The matrix hides something** (medium): an `exclude` that drops the version `.nvmrc`, `engines` or `requires-python` names; a `fromJSON` matrix that can be empty, which skips the job and passes. V214.
8. **A schedule that is dead or races** (low to medium; high when it is the only check of a backup): disabled after 60 days without activity; two schedules writing one target. Needs a settings read. V216.

## Security fallback lane

Runs only when neither `ci-security-scan` nor `iac-scan` is installed, on GitHub only: untrusted input in `run:`, wide permissions, privileged triggers with untrusted code, unpinned containers and actions. Every row is tagged `security-class (owner pack not installed)`.

## Prove it

Seed `exit 1` as the gate's first line in a sandbox repository the user names, never on the user's own branches: every required check and every deploy behind it must end red. [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps, V209 to V216. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 7 to § 16, § 41, § 43, § 44. No fix adds a mask, a path filter or a retry to a gate, or renames a required check.

## Output

One line per finding, one word per class, all eight:

```
<file:line>  critical  §4 deploy not held  <job, what it feeds, platform row, what happens>. Fix: <the change>. Proof: <graph row | V212 result>
unconfirmed: <file:line>  <what could not be read, and the command>
§1 2 found · §2 none · §3 UNREADABLE · … · §8 no schedule · routed: <n> · not run: <lane, why>
```

A critical or high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
