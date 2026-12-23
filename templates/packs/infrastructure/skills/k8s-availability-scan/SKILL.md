---
name: k8s-availability-scan
description: "Use when asked whether a Kubernetes service survives a node drain, a rollout, a scale event or a restart, or to check requests, probes, PodDisruptionBudgets, HPA, KEDA, spread, preStop, grace periods, StatefulSets or a one-replica ingress controller before release."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: k8s-availability-scan

A drain, a rollout, a scale event and a SIGTERM happen every week. This skill asks, for **each workload in each deployed environment**, whether they cost a request. It reads the **render**, not the source.

A candidate is a finding when the environment is **deployed**, the event happens there, no control handles it (a LimitRange, an autoscaler's floor, leader election in code, a mesh), and every number comes from a file.

**The floor**: KEDA `minReplicaCount` (default 0), else HPA `minReplicas` (default 1), else `spec.replicas` (default 1). A budget is judged against `max(floor, 1)`.

## Run it

`SCAN=<k8s-render-scan's folder> bash scripts/k8s-availability-scan.sh <root>` from this skill's folder. The first column is the class. `route:` rows belong to another skill, `ctx:` rows are numbers to add up. An environment missing from the render is `blocked`, never clean.

Without Bash: read base and overlays together. **Write one line per workload and environment: floor, budget, requests, the three probes, strategy, preStop + drain + grace, spread, autoscaler. Then ask every class of every line.**

## Classes

### 1. Requests
No CPU or memory request on any container (init and sidecars too); no memory limit; a quota that will reject the pod; memory promised many times over (low). **A missing CPU limit is not a fault.** A container with only limits gets requests from them. Medium.

### 2. Probes
A served container with no readiness; the same check for both probes when it reads a dependency; a slow start with only `initialDelaySeconds`; an `exec` probe at the default 1 s. Safe: identical but shallow (low); none on Jobs. A liveness that checks the database: performance `request-path-scan` §15. Medium.

### 3. Disruption budget
A budget that allows nothing at the floor: `minAvailable: 1` on one replica or on KEDA minimum 0, `maxUnavailable: 0`: every drain waits for ever. **Blocker** in production. None on a served workload with 2 or more; a selector that matches no pod: medium. Fix by raising the floor or loosening it; **never add a budget to one replica** (`THR-K8S-PROD-FLOOR`).

### 4. Autoscaling
CPU or memory metric (or an HPA with none: CPU) on a container with no request: it never scales. High. A manifest that renders `replicas` beside an autoscaler: each apply resets it (plain manifests here; Helm, Kustomize and Argo in `k8s-render-scan`). High. A served workload with a KEDA floor of 0; an HPA and a VPA on one resource; medium. K-HPA-MINMAX: no written maximum, KEDA's default is 100 (`THR-SCALE-CEILING`).

### 5. Spread
Two or more replicas that need a guarantee and have none, on a cluster with several nodes; a hard zone rule that leaves pods Pending; required anti-affinity with too few nodes. The scheduler already spreads softly: usually low. Read the node count in the runbook or IaC first.

### 6. Rollout
`maxSurge: 0` with `maxUnavailable: 0` and a selector the labels do not meet are rejected: **blocker**. RollingUpdate with a ReadWriteOnce volume: high. One replica with `maxUnavailable: 1`; `Recreate` or overlap for a writer with no leader election: medium. `revisionHistoryLimit: 0`: low.

### 7. Shutdown (`THR-SHUTDOWN-GRACE`)
`preStop + the app's drain + 5 s` must fit in `terminationGracePeriodSeconds` (30 when unset). **The drain is often a constant in the code: read it for every service.** A served pod with no preStop; `exec sleep` longer than the grace (nothing checks it); a proxy sidecar that dies first or keeps a Job alive. Medium; high when the killed work is a payment, a mail or another side effect.

### 8. StatefulSet
`serviceName` with no headless Service; `whenDeleted: Delete` on real data (high); a changed volume template, which resizes nothing. Medium.

### 9. Platform pieces on one replica
The ingress or gateway controller, cert-manager, KEDA, metrics-server, CoreDNS, installed by a runbook or Argo with no replica count and no budget: the chart's defaults are its config, read at the **pinned** version (`helm show values`). Not pinned: Unconfirmed. High on the request path; else medium.

## Prove it

Shapes: [`k8s-availability.md`](../../../../snippets/proof-oracles/k8s-availability.md) V268 to V273, [`k8s-render.md`](../../../../snippets/proof-oracles/k8s-render.md) V267. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 1 to § 11, § 42, § 44 to § 47, § 60, § 61.

- In files: the arithmetic with each number's `file:line`.
- On a **scratch** kind cluster, `--kubeconfig "$SCAN/kind.kubeconfig"` on every call, never the user's context: an eviction with dry-run answers 429 (§3); `ScalingActive` is False (§4); server dry-run rejects the shape (§6); 5xx under load during a restart (§7). No cluster: Unconfirmed with the command.
- A blocker or high finding is read again by `@k8s-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

One step down on a deployed non-production environment; Hardening when nothing deploys it; written temporary sizing with an exit condition is `accepted-risk`.

Neighbours: ports, config and network policy `k8s-wiring-scan`; removed APIs and retired controllers `k8s-api-version-scan`; chart pins `iac-state-scan` §3; the signal chain in the image devops `deploy-safety-scan`; privilege security `iac-scan`; pool × replicas database `connection-config-scan`; cost of the maximum `iac-cost-scan` §8.

## Output

```
<source file:line>  blocker  §3 K-PDB-BLOCK  <kind/name, env>: floor <n> (<file:line>), <what stops>. Fix: <change>. Proof: <arithmetic | cluster result | unconfirmed: command>
§1 2 found · §2 none · … · blocked: <env, why> · not run: <why>
```

Cite the source file, not the render. All nine classes get a state.
