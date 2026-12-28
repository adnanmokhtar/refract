---
description: "Checks how a project is built, shipped and run (CI, Dockerfiles, compose, deploy scripts, releases, rollouts) before a launch, more traffic or a handover: findings by line and a GO or NO-GO. Read-only. Not to fix them (/devops-fix)."
kind: command
pack: devops
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /devops-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--contexts=<a,b>] [--settings | --settings-dir=<dir>] [--sandbox=<owner/repo>]

Find where a red build reaches users, or where a routine event (a second push, a restart, a cold start, a rollback) hurts them. **Read freely first, then ask:** the questions add to what you see and never limit it.

## 1. Scope

A diff against the base branch (default `main`), or everything with `--whole-repo` or no diff: CI on any platform, images and entrypoints, compose, deploy and release scripts, manifests, release config, flags, plus each service's start file, config schema and `.env.example`. `--classes=` keeps only those families: `pipeline`, `cache`, `release`, `deploy`, `parity`, `container`, `compose`, `delivery`, `gitops`.

1. **Read every file whole and write down everything wrong**, with its `path:line`, before you look at § 2. A file with one fault often holds three.
2. **Join the files:** who runs this, with which file set, variables and replicas?
3. **Put § 2 to each file.** Name every class: found, or looked and none, or no such file.
4. **Refute** (§ 3), then report all that is left.

About 60 files or fewer: one reader, no helpers. More: also run each detector's `scripts/<skill>.sh <root>`, split the files (not the classes) among at most 4 helpers, each doing steps 1 to 3 with this page, and merge and refute yourself. A detector skill (in brackets below) opens only when its class needs proof this page does not give.

## 2. The questions

**CI files** [`pipeline-integrity-scan`, `pipeline-cache-scan`]
- Can the gate fail? A mask, `exit-code: 0`, `catchError`. Is an exit code lost: a pipe with no `pipefail` (GitHub's default shell), a script where only the last command counts?
- Can a required check pass by being skipped, or never report? Path filters, a job `if:`, no `merge_group`, an aggregator that lets `cancelled` through.
- Does a deploy or publish run after a failed test? `always()`, `needs` that misses the tests, `workflow_run` with no conclusion check. Can anyone ship any branch?
- A job or deploy wait with no timeout; a matrix that drops a runtime the project declares, or can be empty; a schedule that is disabled.
- A cache that restores an installed tree on a key without the lockfile hash, architecture or runtime version, or skips the install on a partial hit? Image builds that share one cache scope, export only the last stage, or key on the commit? An "affected" run without the base commit? Old PR runs piling up?

**Dockerfile and entrypoint** [`container-build-scan`]. Judge the stage that ships, through its `FROM` chain.
- Does SIGTERM reach the app, on **every** exit path of the entrypoint?
- Is the final user root by inheritance or an empty `ARG`? A name, where the pod sets `runAsNonRoot` and no `runAsUser`?
- Can the healthcheck succeed? Its program is in the final base, its port is the one **this** app listens on, its path exists.
- Is the lockfile enforced inside the build? `CI=true` outside does not reach `RUN`. Which ignore file applies to this build context, and does the install come after `COPY . .`?
- Can a `RUN` fail and still pass? A heredoc without `set -e`, a pipe, an `ARG` a stage never declares.
- Built on one libc or architecture and copied to another? A base past end of life, or not the runtime CI, `.nvmrc` and the other images use?
- Dev dependencies, compilers or a recursive `chown` in what ships? A second `CMD`? A claim of reproducible builds the file cannot give?

**Compose and host scripts** [`compose-scan`]. For each server command, write down the exact file set it loads.
- `up` with no `-f` also loads the override file: do debug ports, source mounts or dev commands reach the server?
- Does a service start before what it needs is ready (list-form `depends_on`, `service_started`), or wait on a healthcheck that is missing or can never pass? Fine: the app retries its connection.
- Is each healthcheck's command in that image, in that service's protocol, split into words correctly?
- Which `${VAR}` renders empty with only a warning? Does a database lose its data on `down` and `up`, or through an overlay that resets its volume?
- Can the declared replicas start (`container_name`, a fixed host port)? A one-shot that restarts for ever, a server that never does, a `stop_grace_period` shorter than the app's own drain? Images with no version, a profiled service never started?

**Deploys and manifests** [`deploy-safety-scan`, `gitops-audit`]
- Can several processes run one migration at once? Boot, entrypoint or init container, times replicas, in **every** place that starts the image, with a runner without a lock (MikroORM, TypeORM, Drizzle, Sequelize, Alembic, Django; Prisma, Knex, Flyway wait). One replica, a release phase or one job waited on is fine.
- Does the migration run after the new code, or can an automatic rollback put old code on a contracted schema?
- Can a push cancel a running deploy, or two deploys of one environment overlap? Does production lack an environment with reviewers and a branch rule?
- Does the deploy report success without waiting for the rollout? Would the smoke test pass on the old version?
- Does each server **and worker** handle SIGTERM and finish its work? NestJS hooks need `enableShutdownHooks()` or a handler that calls `close()`.
- Which keys does the code read that production never declares, and when does it notice: at boot, or on a customer's request?
- Does a script change what a GitOps controller owns, suspend it with no resume, or can drift stay unseen?

**Releases** [`release-integrity-scan`, `release-security`]
- Is the image deployed the one tested and scanned? A second build after the scan, a build inside the deploy, a scan or deploy by tag.
- Can a tag publish from an unreviewed commit? Does a re-run overwrite a version? Do two producers write one tag? Do the version sources disagree?
- Does the release PR run no checks because `GITHUB_TOKEN` opened it? Would the signature check accept any workflow, any repository, or a failure?
- Does cleanup delete the version you would roll back to, or is the rollback a tag that moves?

**Canary and flags** [`progressive-delivery`]
- Can the analysis fail? A condition always true, `failureLimit` at or above `count`, `dryRun`, a query on all traffic or on a series nothing emits.
- Does a flag turn the risky path on when the provider is down? Is it read once at boot or built into the bundle, though called a kill switch?
- Keys declared and never read, read and never declared, finished and still there; production ahead of staging.

**Anything else wrong that no question named?** Report it too. A security fault you saw (root, an open port, a secret, untrusted input in CI) is one line, `owner: /security-audit`.

## 3. Refute every candidate

On the file: does this path ship; does the event happen (replicas, a second push, a restart); is it already handled elsewhere (an app retry, a wrapper, an overlay, a comment that states a design, which you check); what is the default in this version? A dev-only file is not a finding unless a server loads it. Both ends seen: a finding. One link you cannot read: `unconfirmed`, with the command that settles it. A tool that failed or parsed nothing is `NOT-RUN`, never clean. Settled cases: [`precedents/devops.md`](../../../snippets/precedents/devops.md).

A critical or high finding on more than 60 files gets one second reader (`@verifier`, mode `refute`) before it is reported.

`--settings` allows read-only `gh api` reads; `--settings-dir=<dir>` and `--contexts=` read saved ones. Without them say `UNREADABLE`, never "no protection". `--sandbox` names the only repository a seeded failure may touch. Never contact a cluster, push, or edit what you audit.

## 4. Report

**Every confirmed finding, never the top ones and never a count in place of the lines.** One line per fault, opening with the `path:line` of the line that is wrong, then what goes wrong, when, and the fix. Different fixes are different lines, even in one file. Each line stands alone: name the field or call, the value or moment that breaks it, and the harm; never "same", a bare label or a shortened path. When only real problems are asked for, print nothing about code you cleared.

```
scripts/release.sh:14  high  deploy  <what happens, and when>. Fix: <the change>. Proof: <read, or the command>
Looked, none: <classes>   No such file: <groups>   Not run: <tool: why>
NO-GO | GO-UNVERIFIED (<n> open) | GO
```

`NO-GO`: a critical or high finding. `GO-UNVERIFIED`: none, but something important could not be read. Critical: untested code or an unscanned image reaches production, a deploy cancelled halfway, a migration applied twice.

In a project (not a read-only target) write the same to `ai/audits/<YYYY-MM-DD>-devops.md`, ending with `## What to do next`: a numbered list, MUST FIX, SHOULD FIX, OPTIONAL, each with `file:line`, fix, and the check that proves it. `/devops-fix` reads that list.
