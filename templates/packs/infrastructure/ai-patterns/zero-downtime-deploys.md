---
name: zero-downtime-deploys
description: "Pattern: deploys no user notices (rollout strategy, expand-contract migrations, readiness, graceful shutdown, rollback)."
kind: ai-pattern
pack: infrastructure
---

# Pattern: Zero-Downtime Deploys

> **Hard rule.** The old and the new version run at the same time, so schema, messages and APIs work for both: migrations go expand, backfill, contract, over several deploys. A readiness probe gates traffic. SIGTERM drains what is in flight. A deploy without a readiness probe, or a migration that breaks the version before it, is forbidden.

**Cite, or halt:** the readiness handler · the SIGTERM handler (stop accepting, finish requests **and jobs**, close pools) · the `preStop` delay or the platform's connection draining: a readiness probe alone does not prove that no request is dropped · each schema statement's lock and its phase · `ai/runbooks/rollback-<service>.md`, written before the deploy.

## Pick the rollout

Rolling is the usual one: `maxSurge: 1`, `maxUnavailable: 0`. What the others are chosen without:

- **Blue-green** still has one database: the schema rules apply.
- **Canary** is gated by error rate, p95 and one business number, compared side by side with stable, never by a person watching.
- **Feature flag**: an owner and an end date.
- **Shadow traffic**: reads only; shadowed writes happen twice.

## Migrations

Expand steps run before the code that needs them; contract steps after the last version that could read the old shape. So "migrate first or deploy first" has no single answer. Locks, `lock_timeout`, NOT NULL, renames, concurrent indexes: `ai/patterns/migrations.md` (database pack). Without it: every migration session sets `lock_timeout`, since a blocked `ACCESS EXCLUSIVE` makes every later query queue behind it, and a bare `SET NOT NULL` scans the table under that lock unless a validated `CHECK (… IS NOT NULL)` exists.

## Graceful shutdown

Endpoint removal and SIGTERM start **at the same moment**: for a short time proxies still send requests to a pod that is closing. The application cannot fix that; a delay before SIGTERM can:

```yaml
terminationGracePeriodSeconds: 45
containers:
  - name: api
    lifecycle:
      preStop:
        sleep: { seconds: 10 } # native, GA in 1.34; older cluster: exec ["sleep","10"], needs the binary
```

- The delay is longer than your proxies and load balancer need: watch for 5xx during a rollout.
- Delay + the app's own drain (often a constant in the code) + 5 s fits inside the grace period (`THR-SHUTDOWN-GRACE`), or the pod is killed mid-drain. The API server rejects a native sleep that is too long; it does not check `exec`. `k8s-availability-scan` § 7 does.

## Forbidden

A deploy by hand around CI · a schema change with no `lock_timeout` · a rolling update of a Service-backed workload with no `preStop` · a rollback plan written after the failure · a canary nobody gates.
