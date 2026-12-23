---
name: zero-downtime-deploys
description: "Pattern: deploys no user notices (rollout strategy, expand-contract migrations, readiness, graceful shutdown, rollback)."
kind: ai-pattern
pack: infrastructure
---

# Pattern: Zero-Downtime Deploys

> **Hard rule.** The old and the new version run at the same time, so schema, messages and APIs work for both: migrations go expand, backfill, contract, over several deploys. A readiness probe gates traffic. SIGTERM drains what is in flight. A deploy without a readiness probe, or a migration that breaks the version before it, is forbidden.

**Use it** for any service with real traffic. **Not needed** for a tool with agreed maintenance windows, or a batch job nobody calls.

**Cite, or halt**
- The readiness probe and its handler, as `path:line`.
- The SIGTERM handler: stop accepting, finish requests and jobs, close pools.
- The `preStop` delay, or the platform's connection draining. A readiness probe alone does not prove that no request is dropped.
- For each schema statement: the lock it takes, and whether it scans the table.
- The phase of each rename or NOT NULL (expand, backfill, contract).
- The rollback runbook, `ai/runbooks/rollback-<service>.md`, written before the deploy.
- "All migrations are backward compatible" counts only with the migration listing and the lint rule beside it.

## Pick the rollout

| Strategy | For | Price | Rollback |
|---|---|---|---|
| Rolling (`maxSurge: 1`, `maxUnavailable: 0`) | the usual service | mixed versions for a while | redeploy the previous image: minutes |
| Blue-green | risky change, instant way back | double the capacity; one database, so schema rules still apply | flip traffic: seconds |
| Canary, 1 → 10 → 50 → 100% | a change to measure on real users | traffic splitting; must be gated by error rate, p95 and one business number, never by a person watching | stop and return to stable |
| Feature flag | behaviour for some users | dead branches: each flag has an owner and an end date | flag off: seconds |
| Shadow traffic | load on a read path | reads only: shadowed writes happen twice | stop copying |

## Migrations

Expand steps run before the code that needs them; contract steps after the last version that could read the old shape. So "migrate first or deploy first" has no single answer.

- **Set `lock_timeout` in every migration session.** A blocked `ACCESS EXCLUSIVE` makes every later query queue behind it: a migration that waits is worse than one that fails.
- **NOT NULL on a big Postgres table.** Add the column nullable, deploy code that writes it, backfill in batches, then:

  ```sql
  ALTER TABLE users ADD CONSTRAINT users_phone_nn CHECK (phone IS NOT NULL) NOT VALID; -- no scan
  ALTER TABLE users VALIDATE CONSTRAINT users_phone_nn; -- scans, reads and writes go on
  ALTER TABLE users ALTER COLUMN phone SET NOT NULL;    -- the proof exists: no scan
  ALTER TABLE users DROP CONSTRAINT users_phone_nn;     -- in its own statement
  ```

  A bare `SET NOT NULL` scans the table under an exclusive lock.
- **Index.** `CREATE INDEX CONCURRENTLY`, which cannot run in a transaction: most migration tools open one, so use their switch. If it fails it leaves an INVALID index: drop it and retry.
- **Rename.** Add the new column, write both, backfill, read the new one, drop the old one: five deploys.
- Other engines have their own online forms: read their page before production.

## Graceful shutdown

Endpoint removal and SIGTERM start **at the same moment**. For a short time proxies still send requests to a pod that is closing. The application cannot fix that; a delay before SIGTERM can:

```yaml
terminationGracePeriodSeconds: 45
containers:
  - name: api
    lifecycle:
      preStop:
        sleep: { seconds: 10 } # native, GA in 1.34; older cluster: exec ["sleep","10"], needs the binary
```

- Longer than the time your proxies and load balancer need: measure it by watching for 5xx during a rollout.
- Delay + the app's own drain time + 5 s fits inside the grace period (`THR-SHUTDOWN-GRACE`), or the pod is killed mid-drain. The drain time may be a constant in the code. The API server rejects a native sleep that is too long; it does not check `exec`. `k8s-availability-scan` § 7 does.

## See it

Mark each deploy on the dashboards, put the version on error-rate metrics, and compare canary with stable side by side.

## Forbidden

A deploy by hand around CI · a schema change with no `lock_timeout` · a rolling update of a Service-backed workload with no `preStop` · a rollback plan written after the failure · a canary nobody gates.
