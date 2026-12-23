---
name: deployment
description: "Pattern: Deployment"
kind: ai-pattern
pack: devops
---

# Pattern: Deployment

> **Hard rule.** Every deploy is an immutable artifact, undone by one command, and passed smoke tests on staging. No hand-edits and no `:latest` in production. If a deploy is too risky for a Friday, the path is unsafe every day: fix the path.

**Use it** when a staging like production exists. **Not** for local-only work or one-off scripts. No environment yet: make one first.

**Before a production deploy, cite:** the rollback runbook (`ai/runbooks/rollback.md`), the migration's place in the order, where each new variable's secret comes from, and the readiness handler, separate from liveness.

## The path

```
merge → checks → build ONCE, record the digest → scan that build → push by digest
      → staging, by digest → smoke test → approval → migration job, alone, waited on
      → rolling deploy of the SAME digest → health check moves traffic → old instances stop
```

## Migrations and code

Old and new code run together on one schema. Ask which one would break.

| Change | Order |
|---|---|
| Adds (nullable column, table, index) | Migration **before** the code |
| Removes or narrows (drop, new NOT NULL) | Migration **after** the code that stopped using it is fully out |
| Rename, type change, a column that moves | Neither: at least **two releases** |

```
expand    add the new shape beside the old
backfill  copy data in batches
deploy    write both, read the new
          check: nothing reads the old shape any more (search, query logs, wait)
contract  drop the old shape, in a LATER release
```

The last step is what makes going back impossible, so it ships alone. Each PR says which step it is.

**Who runs it.** At boot or in an init container it runs once per pod, per restart: three replicas, three runs at once, and many tools take no lock. Run it once:

```
delete the previous migration Job (or ttlSecondsAfterFinished)      # a fixed-name Job cannot be applied again
apply the migration Job ALONE, with the new digest
kubectl wait --for=condition=complete job/<migrate> --timeout=<n>   # a failure stops the release here
apply the Deployments, then wait for the rollout
```

A platform's release step, or a tool with a lock and one leader, is as good. Never apply the Job together with the Deployments.

## Promote the same digest

A rebuild of the same commit is another artifact. A tag is a pointer anyone who can push may move. Use kustomize `images[].digest`, `crane copy <src>@<digest> <dst>` or the platform's own flag, and write the digest in `ai/runtime/deploys.md`: it is also the rollback target.

## Rollback

One command to the previous digest. **It moves the code only**: schema, cache, queue and flags stay as the bad deploy left them, so check them first (`/rollback-deploy`). Check that the old image is kept: `revisionHistoryLimit`, the registry's cleanup.

## Health

- **Liveness:** is the process alive? Failing means *restart me*. It never checks a database.
- **Readiness:** can it serve now? Failing means *send me no traffic*.

Use the project's paths; for a new service `/healthz` and `/readyz`.

## Secrets and signals

Local: `.env`, ignored by git, with `.env.example` committed. Production: a secret manager; rotated each quarter and at once after a leak. JSON logs, rate/errors/duration per endpoint, a trace id through every service, alerts on errors, latency and saturation.

## Review checklist

For a PR that touches a migration, manifest, Dockerfile or deploy job:

- [ ] The migration is named: adds, removes, or which step.
- [ ] If it removes: the code that stopped using it has run long enough that the rollback target does not use it either.
- [ ] Someone looked at the lock it takes and how long, on the real table size.
- [ ] It can be undone, or a written forward fix is faster than the outage.
- [ ] It runs once per release, before the rollout, waited on.
- [ ] No secrets in the diff (`git diff | gitleaks detect --pipe`).
- [ ] Liveness and readiness are both there, and different.
- [ ] Non-root in the **final** stage; base pinned and supported.
- [ ] The digest staging ran is the one deployed.
- [ ] CI is green, scan included.

## Forbidden

- Deploying when you could not go back, or with nobody watching.
- Adding and removing in one release. An untested migration in production.
- Skipping staging; merging on red; changing a server by hand.
- Secrets in image layers. A liveness probe that calls another service.
