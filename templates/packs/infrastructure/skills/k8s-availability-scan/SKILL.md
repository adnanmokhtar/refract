---
name: k8s-availability-scan
description: "Finds Kubernetes workloads that drop requests on a node drain, rollout, scale event or restart: requests, probes, disruption budgets, HPA, KEDA, spread, preStop, StatefulSets, one-replica controllers. Not ports or config (k8s-wiring-scan)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# k8s-availability-scan

Asks of **each workload in each deployed environment**, on the **render**, whether an ordinary event costs a request. A finding needs the event to happen there, nothing that handles it (a LimitRange, an autoscaler's floor, leader election in code, a mesh), and every number from a file.

**The floor**: KEDA `minReplicaCount` (default 0), else HPA `minReplicas` (default 1), else `spec.replicas` (default 1). A budget is judged against `max(floor, 1)`.

## Run it

`SCAN=<k8s-render-scan's folder> bash scripts/k8s-availability-scan.sh <root>` from this skill's folder. The first column is the class. `route:` rows belong to another skill, `ctx:` rows are numbers to add up. An environment missing from the render is `blocked`, never clean.

Without Bash, or few workloads: read base and overlays together. **Write one line per workload and environment: floor, budget, requests, the three probes, strategy, preStop + drain + grace, spread, autoscaler. Then ask every class of every line.**

## Classes

- **§1 Requests** (medium): none on some container, init and sidecars too; no memory limit; a quota that will reject the pod; memory promised many times over (low). **A missing CPU limit is not a fault**, and a container with only limits gets requests from them.
- **§2 Probes** (medium): a served container with no readiness; one check for both probes when it reads a dependency; a slow start with only `initialDelaySeconds`; `exec` at the default 1 s. Safe: identical but shallow (low); none on Jobs. A liveness that checks the database: performance `request-path-scan` §15.
- **§3 Disruption budget**: allows nothing at the floor (`minAvailable: 1` on one replica or a KEDA minimum of 0, `maxUnavailable: 0`), so every drain waits for ever: **blocker** in production. None on 2 or more served replicas, or a selector that matches no pod: medium. Raise the floor or loosen it; **never add a budget to one replica** (`THR-K8S-PROD-FLOOR`).
- **§4 Autoscaling**: a CPU or memory metric (an HPA with none means CPU) on a container with no request never scales (high). `replicas` rendered beside an autoscaler, reset at each apply (high; plain manifests here, Helm, Kustomize and Argo in `k8s-render-scan`). A served workload with a KEDA floor of 0; HPA and VPA on one resource (medium). K-HPA-MINMAX: no written maximum, KEDA's default is 100 (`THR-SCALE-CEILING`).
- **§5 Spread** (usually low: the scheduler already spreads softly): a guarantee needed and absent on several nodes; a hard zone rule that leaves pods Pending; required anti-affinity with too few nodes. Read the node count first.
- **§6 Rollout**: `maxSurge: 0` with `maxUnavailable: 0`, or a selector the labels do not meet: rejected (**blocker**). RollingUpdate with a ReadWriteOnce volume (high). One replica with `maxUnavailable: 1`; `Recreate` or overlap for a writer with no leader election (medium). `revisionHistoryLimit: 0` (low).
- **§7 Shutdown** (`THR-SHUTDOWN-GRACE`; medium, high when the killed work is a payment, a mail or another side effect): `preStop + the app's drain + 5 s` must fit in `terminationGracePeriodSeconds` (30 unset). **The drain is often a constant in the code: read it for every service.** Also no preStop on a served pod; `exec sleep` longer than the grace; a proxy sidecar that dies first or keeps a Job alive.
- **§8 StatefulSet** (medium): `serviceName` with no headless Service; `whenDeleted: Delete` on real data (high); a changed volume template, which resizes nothing.
- **§9 Platform pieces on one replica** (high on the request path, else medium): ingress or gateway controller, cert-manager, KEDA, metrics-server, CoreDNS, installed by a runbook or Argo with no count and no budget. The chart's defaults are its config, read at the **pinned** version (`helm show values`); not pinned: Unconfirmed.

One step down on a deployed non-production environment; Hardening when nothing deploys it; written temporary sizing with an exit condition is `accepted-risk`.

## Proof

Shapes: [`k8s-availability.md`](../../../../snippets/proof-oracles/k8s-availability.md) V268 to V273, [`k8s-render.md`](../../../../snippets/proof-oracles/k8s-render.md) V267. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 1 to § 11, § 42, § 44 to § 47, § 60, § 61.

- In files: the arithmetic, each number with its `file:line`.
- On a **scratch** kind cluster, `--kubeconfig "$SCAN/kind.kubeconfig"` on every call, never the user's context: a dry-run eviction answers 429 (§3); `ScalingActive` is False (§4); server dry run rejects the shape (§6); 5xx under load during a restart (§7). No cluster: Unconfirmed with the command.
- A blocker or high finding is read again by `@k8s-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: removed APIs and retired controllers `k8s-api-version-scan`; chart pins `iac-state-scan` §3; the signal chain in the image devops `deploy-safety-scan`; privilege security `iac-scan`; pool × replicas database `connection-config-scan`; cost of the maximum `iac-cost-scan` §8.

## Output

```
<source file:line>  blocker  §3 K-PDB-BLOCK  <kind/name, env>: floor <n> (<file:line>), <what stops>. Fix: <change>. Proof: <arithmetic | cluster result | unconfirmed: command>
§1 2 found · §2 none · … · blocked: <env, why> · not run: <why>
```

Cite the source file, not the render. All nine classes get a state.
