---
name: deploy-safety-scan
description: "Use when asked whether a deploy is safe, or to review a deploy script, deploy job, migration step, manifest or service start-up. Finds migrations run by every copy, deploys that cancel or overlap, no rollout wait, no SIGTERM handler, config production never declares."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: deploy-safety-scan

A deploy is safe when what every release causes costs nothing: many copies booting at once, a second push while the first runs, a crash-looping image, SIGTERM to every old copy, production reading its config. No single file shows it. Join them:

- the migration runner, where it runs, how many copies start, and its lock;
- the deploy command, its lock, its environment, and the wait after it;
- the app's signal handler, the image's PID 1, and the time allowed to stop;
- the keys the code reads, and the keys each environment declares.

A candidate is a finding when it reaches a real environment (not a per-PR preview or a local stack), the event happens (two copies or more **on the render**, two triggers, a stop), nothing already handles it, and both ends are named. Severity follows the environment, never a job's name.

## Run it

`bash scripts/deploy-safety-scan.sh <root>` from this skill's folder. `0a`-`0d` files, render, job graph, and one `UNIT` row per deploy (`mutex=`, `env=`, `unwaited=`, `smoke=`, `version=`, `migrate=`). `1a`-`1e` migrations: each call and where it runs, replica floors, controls. `2` locks outside GitHub. `5a`-`5c` handlers and drain numbers. `6a`, `6b` keys read against keys declared, runtime versions. `ci-graph.py` exit 2 is NOT-RUN. A failed render makes its replica rows `blocked`.

Without Bash: read every deploy script, deploy job, manifest, overlay, entrypoint, service start file, config schema and `.env.example`, and ask every question below.

## Classes

### 1. Migrations
- **Run by many.** A migrate call at boot, in an entrypoint or an init container, on a service with two copies or more, with a runner that has no lock: a backfill is applied once per copy, or copies crash. MikroORM, TypeORM, Drizzle, Sequelize, Django and Alembic have no lock; Prisma, Knex, Flyway, Liquibase, golang-migrate and EF Core 9 wait. The table is in [`references/runners-and-shutdown.md`](references/runners-and-shutdown.md). Count copies in every place that starts the image: a worker with `replicas: 2` migrates twice, and an API and a worker that both migrate race each other.
- **Wrong order.** The migration runs after the new code, or a job applied together with the rollout it should come before.
- **Blocks the next release.** A Helm hook with no delete policy, or a job with a fixed name.
- **Rollback over a contract.** An automatic rollback in a release that also drops or renames a column.

Fine: one copy behind a lock; one leader; a platform release phase; one job applied alone and waited on. On MySQL and Oracle a half-run migration stays half-applied. V227. High, critical on MySQL.

### 2. Two deploys at once
`cancel-in-progress: true` over a deploy job stops an apply halfway. No lock, a group keyed on the commit, or two workflows with different group names for one environment let an older version finish last. GitLab: `resource_group`, and never `interruptible: true` on a deploy. Jenkins: `disableConcurrentBuilds()` or `lock`. Fine: cancelling PR checks; an expression that turns cancel off for the deploy branch; a script one person runs. V228. High.

### 3. Production with no gate
A production deploy with no `environment:`, or an environment with no reviewers or branch rule. The rules live in settings: a 403 is `UNREADABLE`, not absent. V229. High.

### 4. Success before the rollout ends
`kubectl set image`, `kubectl apply`, `helm upgrade` with no `--wait`, an ECS update or a `docker compose up -d` with no wait: the job is green while the new version crashes. Or the smoke test cannot tell the new version from the old one. Fine: `rollout status --timeout`, `--wait`, a smoke that compares the version, objects with no rollout (a ConfigMap), a GitOps commit. V230. High.

### 5. Shutdown, in the code
Does each server and worker handle SIGTERM and finish what it started? NestJS runs `onModuleDestroy` only with `enableShutdownHooks()` or a handler that awaits `app.close()`. Node with no handler exits at once. A queue worker needs `worker.close()`. Read the start file of every service. Then two joins: does the signal reach the process (`container-build-scan` §2), and is the drain shorter than the time allowed (`preStop` + drain + 5 s within the grace, `THR-SHUTDOWN-GRACE`)? Fine: a handler in a loop over signal names; gunicorn and uvicorn own SIGTERM. V231. High.

### 6. Config and runtime per environment
A key the code reads that no `.env.example`, compose file or manifest declares. Ask when it is noticed: at boot with the key named is loud; read inside a request or a webhook with no default fails on a customer. A key an environment sets but a schema refuses is the same fault. Compare the runtime in `.nvmrc`, `engines`, CI and every `FROM`. Fine: keys the platform sets (`PORT`, `NODE_ENV`), a safe default, a schema checked at boot. A `secretRef` hides keys: then `unconfirmed`. V234. Medium, high when read on a request.

## Prove it

Oracles: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps. Platform facts: [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md) C1 to C3. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 15, § 22 to § 28, § 42. Before any `kubectl`, `helm` or render: `SCAN=$(mktemp -d); export KUBECONFIG="$SCAN/empty-kubeconfig"; : > "$KUBECONFIG"`. Never a real cluster.

Not this skill: whether a migration statement is safe (`migration-safety`), probes and grace in the manifest (`k8s-availability-scan`), a deploy that skips tests (`pipeline-integrity-scan` §4), canary analysis (`progressive-delivery`). An owner that is not installed: list the row tagged `<class> (owner pack <x> not installed)`.

A high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). No fix may raise a grace period in place of a handler or remove a wait. Changing who or what deploys is the user's decision.

## Output

```
<file:line>  high  §1 migration  <runner and version, where it runs, how many copies, what happens>. Fix: <the change>. Proof: <read | V227 result>
unconfirmed: <file:line>  <the missing link, and the command that settles it>
§1 1 found · §2 none · §3 UNREADABLE · §4 none · §5 1 found · §6 2 found · not run: <lane, why>
```
