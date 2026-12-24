---
description: "Use when asked to audit, review or check how a project is built, shipped or run: CI pipelines, Dockerfiles, compose files, deploy scripts, releases, rollouts, before a launch, more traffic or a handover. Finds gates that cannot fail, deploys that race, containers that never turn healthy. Read-only."
kind: command
pack: devops
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /devops-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--contexts=<a,b>] [--settings | --settings-dir=<dir>] [--sandbox=<owner/repo>]

Find where a red build reaches users, or where a routine event (a second push, a restart, a cold start, a rollback) hurts them. **Read freely first, then ask.** The questions below add to what you see; they never limit it. A detector skill (in brackets) opens only when a class needs proof this page does not give.

## 1. Scope

A diff against the base branch (default `main`), or everything with `--whole-repo` or no diff. Delivery files: CI on any platform, Dockerfile and Containerfile, entrypoints, compose, deploy and release scripts, manifests and charts, release config, flags, plus each service's start file, config schema and `.env.example`. `--classes=` keeps only those families: `pipeline`, `cache`, `release`, `deploy`, `parity`, `container`, `compose`, `delivery`, `gitops`.

1. **Read every file whole and write down everything wrong**, of any kind, with its `path:line`, before you look at § 2. No early stop: a file with one fault often holds three.
2. **Join the files:** who runs this, with which file set, variables and replicas?
3. **Put § 2 to each file** for what you have not seen yet. Name every class: found, or looked and none, or no such file.
4. **Refute** (§ 3), then report all that is left.

About 60 files or fewer: one reader, no helpers. More: also run each detector's `scripts/<skill>.sh <root>`, split the files (not the classes) among at most 4 helpers, each doing steps 1 to 3 with this page, and merge and refute yourself.

## 2. The questions

**CI files** [`pipeline-integrity-scan`, `pipeline-cache-scan`]
- Can the gate fail? `continue-on-error`, `allow_failure`, `|| true`, `exit-code: 0`, `catchError`. Fine on cleanup and declared experimental legs.
- Is an exit code lost? A pipe with no `pipefail` (GitHub's default shell), a multi-line script where only the last command counts.
- Can a required check pass by being skipped, or never report? Path filters, a job `if:`, no `merge_group`, an aggregator that lets `cancelled` through.
- Does a deploy or publish run after a failed test? `if: always()`, missing or empty `needs`, `workflow_run` with no conclusion check.
- Can anyone ship any branch? A free-text `ref`, a deploy on every branch.
- Does a job or a deploy wait have no timeout? Does the matrix drop a runtime the project declares, or can it be empty? Is a scheduled job disabled?
- Does a cache restore an installed tree on a key without the lockfile hash, architecture or runtime version, or skip the install on a partial hit? A download cache behind a locked install is fine.
- Do image builds share one layer-cache scope, export only the last stage, or key on the commit? Does an "affected" run lack the base commit? Do old PR runs pile up?

**Dockerfile and entrypoint** [`container-build-scan`]. Judge the stage that ships, through its `FROM` chain.
- Does SIGTERM reach the app? Shell-form `CMD`, `npm start`, an entrypoint whose last line does not `exec`. Fine: `tini` or `exec "$@"`.
- Is the final user root by inheritance or an empty `ARG`? Is it a name, where the pod sets `runAsNonRoot` and no `runAsUser`?
- Can the healthcheck succeed? Its binary is in the final base (slim has no curl or wget), its port is the one the app listens on, its path exists.
- Is the lockfile enforced inside the build? `npm install`, `pnpm install` without `--frozen-lockfile`, `uv sync` without `--locked`. `CI=true` outside does not reach `RUN`.
- Does the install come after `COPY . .`? Which ignore file applies to this build context?
- Can a `RUN` fail and still pass? A heredoc without `set -e`, a pipe without `pipefail`, `apt-get update` alone, an `ARG` used in a stage that never declares it.
- Are dependencies built on one libc or architecture and copied to another? Is the base past end of life, or not the runtime CI tests?
- Do dev dependencies, compilers or a recursive `chown` ship? Does a second `CMD` cancel the first? Does a document claim reproducible builds the file cannot give?

**Compose and host scripts** [`compose-scan`]. For each server command, write down the exact file set it loads.
- `up` with no `-f` also loads the override file: do debug ports, source mounts or dev commands reach the server?
- Does a service start before what it needs is ready? A list-form `depends_on` or `service_started` waits for nothing. Does it wait on a healthcheck that is missing or can never pass? Fine: the app retries its connection.
- Can each healthcheck pass: is its command in that image, does it speak that service's protocol, is it split into words correctly?
- Which `${VAR}` renders empty with only a warning (a tag, a port, a password)? Fine: `${VAR:?}` or a default.
- Does a database lose its data on `down` and `up`? No named volume, or an overlay that resets it.
- Can the declared replicas start? `container_name` or a fixed host port with more than one replica.
- Does a one-shot job restart for ever, or a long-running service never restart? Is `stop_grace_period` shorter than the app's own drain?
- Untagged or `:latest` images. Is a profiled service never started?

**Deploys and manifests** [`deploy-safety-scan`, `gitops-audit`]
- Can several processes run one migration at once? Boot, entrypoint or init container, times replicas, times a runner without a lock (MikroORM, TypeORM, Drizzle, Sequelize, Alembic, Django have none; Prisma, Knex, Flyway wait). One replica, a release phase or one job waited on is fine.
- Does the migration run after the new code, or can an automatic rollback put old code on a contracted schema?
- Can a push cancel a running deploy, or two deploys of one environment overlap? The group must name the environment, with cancel off.
- Does production lack an environment with reviewers and a branch rule?
- Does the deploy report success without waiting for the rollout? Would the smoke test pass on the old version?
- Does each server or worker handle SIGTERM and finish its work? NestJS hooks need `enableShutdownHooks()` or a handler that calls `close()`.
- Which keys does the code read that production never declares, and when does it notice: at boot, or on a customer's request?
- Does a script change what a GitOps controller owns, suspend it with no resume, or can drift stay unseen?

**Releases** [`release-integrity-scan`, `release-security`]
- Is the image deployed the one tested and scanned? A second build after the scan, a build inside the deploy, a scan or deploy by tag.
- Can a tag publish from an unreviewed commit? Does a re-run overwrite a version? Do two producers write one tag?
- Do the version sources disagree? Does the release PR run no checks because `GITHUB_TOKEN` opened it?
- Would the signature check accept any workflow, any repository, or a failure (`.*`, `--owner` alone, `|| true`)?
- Does cleanup delete the version you would roll back to, or is the rollback a tag that moves?

**Canary and flags** [`progressive-delivery`]
- Can the analysis fail? A condition always true, `failureLimit` at or above `count`, `dryRun`, a query on all traffic or on a series nothing emits.
- Does a flag turn the risky path on when the provider is down? Is it read once at boot or built into the bundle, though called a kill switch?
- Keys declared and never read, read and never declared, finished and still there; production ahead of staging.

**Anything else wrong that no question named?** Report it too. A security fault you saw (root, an open port, a secret, untrusted input in CI) is one line, `owner: /security-audit`.

## 3. Refute every candidate

Try to prove each one wrong, on the file: does this path ship; does the event happen (replicas, a second push, a restart); is it already handled elsewhere (an app retry, a wrapper, an overlay, a comment that states a design, which you check); what is the platform's or tool's default in this version? A dev-only file is not a finding unless a server loads it. Both ends seen: a finding. One link you cannot read: `unconfirmed`, with the command that settles it. A tool that failed or parsed nothing is `NOT-RUN`, never clean. Settled cases: [`precedents/devops.md`](../../../snippets/precedents/devops.md).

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
