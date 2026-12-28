---
name: deployment
description: "Pattern: Deployment"
kind: ai-pattern
pack: devops
---

# Pattern: Deployment

> **Hard rule.** Every deploy is an immutable artifact, undone by one command, and passed smoke tests on staging. No hand-edits and no `:latest` in production. If a deploy is too risky for a Friday, the path is unsafe every day: fix the path.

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
| Rename, type change, a column that moves | Neither: expand, backfill in batches, deploy code that writes both and reads the new, check that nothing reads the old, contract. At least **two releases** |

The contract step is what makes going back impossible, so it ships alone, in a LATER release. Each PR says which step it is.

**Who runs it.** At boot or in an init container it runs once per pod, per restart: three replicas, three runs at once, and many tools take no lock. Run it once:

```
delete the previous migration Job (or ttlSecondsAfterFinished)      # a fixed-name Job cannot be applied again
apply the migration Job ALONE, with the new digest
kubectl wait --for=condition=complete job/<migrate> --timeout=<n>   # a failure stops the release here
apply the Deployments, then wait for the rollout
```

A platform's release step, or a tool with a lock and one leader, is as good. Never apply the Job together with the Deployments.

## Promote the same digest

A rebuild of the same commit is another artifact, and a tag is a pointer anyone who can push may move. Use kustomize `images[].digest`, `crane copy <src>@<digest> <dst>` or the platform's own flag, and write the digest in `ai/runtime/deploys.md`: it is also the rollback target.

## Rollback

One command to the previous digest. **It moves the code only**: schema, cache, queue and flags stay as the bad deploy left them, so check them first (`/rollback-deploy`). Check that the old image is kept: `revisionHistoryLimit`, the registry's cleanup.

## Health

Liveness failing means *restart me*, so it never checks a database. Readiness failing means *send me no traffic*. Use the project's paths; for a new service `/healthz` and `/readyz`.

## Review checklist

For a PR that touches a migration, manifest, Dockerfile or deploy job:

- [ ] The migration is named: adds, removes, or which step. If it removes, the rollback target does not use it either.
- [ ] Someone looked at the lock it takes and how long, on the real table size.
- [ ] It can be undone, or a written forward fix is faster than the outage.
- [ ] It runs once per release, before the rollout, waited on.
- [ ] No secrets in the diff (`git diff | gitleaks detect --pipe`).
- [ ] Liveness and readiness are both there, and different.
- [ ] Non-root in the **final** stage; base pinned and supported.
- [ ] The digest staging ran is the one deployed, and CI is green on it, scan included.

## Forbidden

- Deploying when you could not go back, or with nobody watching.
- Adding and removing in one release. An untested migration in production.
- Skipping staging; merging on red; changing a server by hand.
- Secrets in image layers. A liveness probe that calls another service.
