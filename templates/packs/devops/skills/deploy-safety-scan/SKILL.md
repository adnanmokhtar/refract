---
name: deploy-safety-scan
description: "Checks whether a deploy is safe: deploy script or job, migration step, manifest, service start-up. Migrations run by every copy, deploys that cancel or overlap, no rollout wait, no SIGTERM handler, config production never declares."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: deploy-safety-scan

Find what a routine release breaks: many copies booting at once, a second push while the first runs, a crash-looping image, SIGTERM to every old copy, production reading its config. No single file shows it. Join the migration runner with where it runs, how many copies start and its lock; the deploy command with its lock, environment and wait; the app's signal handler with the image's PID 1 and the time allowed to stop; the keys read with the keys each environment declares. Read-only.

**About 40 files or fewer: read every deploy script and job, manifest, overlay, entrypoint, service start file, config schema and `.env.example`, and put each class to them.** Larger: `bash <this skill's folder>/scripts/deploy-safety-scan.sh <root>`; the group number is the class, `0d` prints one `UNIT` row per deploy (`mutex=`, `env=`, `unwaited=`, `smoke=`, `version=`, `migrate=`). `ci-graph.py` exit 2 is NOT-RUN. A failed render makes its replica rows `blocked`.

A finding reaches a real environment (not a per-PR preview or a local stack), its event happens (two copies or more **on the render**, two triggers, a stop), and both ends are named. Severity follows the environment, never a job's name.

## Classes (the number is the §)

1. **Migrations** (high, critical on MySQL, where a half-run one stays half-applied). V227.
   - **Run by many.** At boot, in an entrypoint or an init container, two copies or more, a runner with no lock: a backfill is applied once per copy, or copies crash. MikroORM, TypeORM, Drizzle, Sequelize, Django and Alembic have none; Prisma, Knex, Flyway, Liquibase, golang-migrate and EF Core 9 wait ([the table](references/runners-and-shutdown.md)). Count copies in **every** place that starts the image: a worker with `replicas: 2` migrates twice, and an API and a worker that both migrate race each other.
   - **Wrong order.** After the new code, or in a job applied together with the rollout.
   - **Blocks the next release.** A Helm hook with no delete policy, a job with a fixed name.
   - **Rollback over a contract.** An automatic rollback in a release that also drops or renames a column.

   Safe: one copy behind a lock, one leader, a platform release phase, one job applied alone and waited on.
2. **Two deploys at once** (high). `cancel-in-progress: true` over a deploy stops an apply halfway. No lock, a group keyed on the commit, or two workflows with different group names for one environment let an older version finish last. GitLab `resource_group`, never `interruptible: true`; Jenkins `disableConcurrentBuilds()` or `lock`. Safe: an expression that turns cancel off for the deploy branch; a script one person runs. V228.
3. **Production with no gate** (high): no `environment:`, or one with no reviewers or branch rule. A 403 is `UNREADABLE`, not absent. V229.
4. **Success before the rollout ends** (high): `kubectl apply` or `set image`, `helm upgrade` with no `--wait`, an ECS update, `docker compose up -d`; or a smoke test the old version would pass too. Safe: a smoke that compares the version, objects with no rollout (a ConfigMap), a GitOps commit. V230.
5. **Shutdown, in the code** (high). Read the start file of **every** service and worker. NestJS runs `onModuleDestroy` only with `enableShutdownHooks()` or a handler that awaits `app.close()`; Node with no handler exits at once; a queue worker needs `worker.close()`. Then two joins: does the signal reach the process (`container-build-scan` §2), and is `preStop` + drain + 5 s within the grace (`THR-SHUTDOWN-GRACE`)? Safe: a handler in a loop over signal names; gunicorn and uvicorn own SIGTERM. V231.
6. **Config and runtime per environment** (medium; high when read on a request). A key the code reads that no `.env.example`, compose file or manifest declares: noticed at boot with its name is loud, inside a request or a webhook it fails on a customer. A key an environment sets but a schema refuses is the same fault. Compare the runtime in `.nvmrc`, `engines`, CI and every `FROM`. Safe: keys the platform sets, a schema checked at boot. A `secretRef` hides keys: `unconfirmed`. V234.

## Prove it

[`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps; platform facts: [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md) C1 to C3; settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 15, § 22 to § 28, § 42, § 47 to § 50. Before any `kubectl`, `helm` or render: `SCAN=$(mktemp -d); export KUBECONFIG="$SCAN/empty-kubeconfig"; : > "$KUBECONFIG"`. Never a real cluster.

Not here: whether a migration statement is safe (`migration-safety`), probes and grace in the manifest (`k8s-availability-scan`), a deploy that skips tests (`pipeline-integrity-scan` §4), canary analysis (`progressive-delivery`). An owner that is not installed: list the row tagged `<class> (owner pack <x> not installed)`. No fix raises a grace period in place of a handler or removes a wait. Changing who or what deploys is the user's decision.

## Output

One line per finding, one word per class, all six:

```
<file:line>  high  §1 migration  <runner and version, where it runs, how many copies, what happens>. Fix: <the change>. Proof: <read | V227 result>
unconfirmed: <file:line>  <the missing link, and the command that settles it>
§1 1 found · §2 none · §3 UNREADABLE · §4 none · §5 1 found · §6 2 found · not run: <lane, why>
```

A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
