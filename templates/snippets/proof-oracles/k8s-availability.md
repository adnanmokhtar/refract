# Proof oracles: infrastructure, Kubernetes availability and rollout

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **T** is a tool on files, **P** the offline plan JSON, **K** a scratch kind cluster, **H** the edge harness, **L** live and read-only, **S** a static trace with both ends, defaults included.

- Copies under `$SCAN`, offline plans and scratch clusters only. No `apply`, `destroy`, `import`, `state mv/rm`, install or patch anywhere else, ever.
- Every `kubectl`, `helm` and `kind` call carries `KUBECONFIG="$SCAN/kind.kubeconfig"`; an unset one is refused, and `~/.kube/config` is never read.
- Terraform: `init -backend=false` on a copy, fake credentials, `plan -refresh=false`, `mock_provider`. Never run `gixy --fix`, `helm dependency update` or `checkov --download-external-modules` in the project tree.
- Read the versions first (Terraform, Kubernetes minor, Helm major, controller tag). Version not read: Unconfirmed, with the probe written out.
- Count objects, not exit codes: a tool that read fewer objects than were rendered is NOT-RUN for the rest. A live target the user did not confirm is `NO-DATA(<target>)`.

Settled questions: [`../precedents/infrastructure.md`](../precedents/infrastructure.md).

## Scratch cluster (`kind-harness.sh`)

`kind-harness.sh` does not ship. Run these commands by hand, in one shell, with the kubeconfig on every
line. A tier K proof whose run did not print their output stays Unconfirmed.

```bash
export SCAN="${TMPDIR:-/tmp}/infra-scan"; mkdir -p "$SCAN"; : > "$SCAN/kind.kubeconfig"
kind create cluster --name infra-oracle --image "kindest/node:v${TARGET_MINOR}" --kubeconfig "$SCAN/kind.kubeconfig"
KUBECONFIG="$SCAN/kind.kubeconfig" kubectl -n default get sa default        # wait for it before creating pods
KUBECONFIG="$SCAN/kind.kubeconfig" kubectl apply --dry-run=server -f "$SCAN/render-prod.yaml"
kind delete cluster --name infra-oracle --kubeconfig "$SCAN/kind.kubeconfig"
```

Use a multi-node config (`nodes: [control-plane, worker, worker]`) for spread, RWO and drain
variants; add metrics-server (`--kubelet-insecure-tls`) for HPA variants. kindnet enforces
NetworkPolicy, so the DNS oracle runs as is. Starting docker or a VM for kind is a side effect the
run reports, and stops when it started it.

## Class variants

### V268. PDB drain: eviction dry-run (`k8s-availability-scan` §3)

- K-PDB-BLOCK: `minAvailable` ≥ the floor or `maxUnavailable: 0`, where the floor is HPA `minReplicas`, KEDA `minReplicaCount` (default 0), Rollout `spec.replicas` or `spec.replicas` (default 1): precedents § 42; a PDB on 1 replica; percentage PDBs against the HPA floor; -MISSING on a served prod workload at ≥ 2 replicas; -ORPHAN (selector matches nothing); -UNHEALTHY (`unhealthyPodEvictionPolicy` not `AlwaysAllow`); K-PDB-API (`policy/v1beta1`); K-HPA-PDB; `matchExpressions` selectors; same namespace only
- pass: on kind, `drain --dry-run=server --ignore-daemonsets` (or an Eviction with `dryRun: ["All"]`) allows ≥ 1 eviction with every pod healthy, per `THR-K8S-PROD-FLOOR`

### V269. Scaling (HPA / KEDA): conditions on kind (`k8s-availability-scan` §4)

- K-HPA-NOREQ (a resource metric on a container with no request → `ScalingActive False`); -REPLICAS (`replicas` rendered on an HPA target, fought on every client-side apply); -MINMAX (`min == max`, `min` 1 on a served prod workload); -VPA (VPA `Auto` on the HPA's metric); -BEHAVIOR; KEDA `minReplicaCount: 0` on a served workload; HPA → StatefulSet / Rollout targets
- pass: HPA `ScalingActive` is True on kind with metrics-server; an apply leaves `.spec.replicas` to the autoscaler; the floor read from the render meets `THR-K8S-PROD-FLOOR`

### V270. Spread: multi-node placement (`k8s-availability-scan` §5)

- K-SPREAD (no constraint where a PDB, SLO or zone-loss requirement needs a guarantee; precedents § 44), -HARD (`DoNotSchedule` that strands a rollout), -ROLLOUT (`matchLabelKeys` missing so old and new ReplicaSets count together); zone constraints on a single-zone cluster are precedents § 8
- pass: on a 3-node kind cluster the replicas place per the declared constraint, and a rollout completes under it

### V271. Rollout shape: dry-run + RWO surge (`k8s-availability-scan` §6)

- K-ROLLOUT-SHAPE (`maxSurge: 0` with `maxUnavailable: 0`, or `maxUnavailable` taking a 2-replica service to 0), -DEADLINE (`progressDeadlineSeconds` shorter than a cold start), K-HISTORY (`revisionHistoryLimit: 0`), K-RWO-ROLLING (an RWO PVC under `RollingUpdate`), K-STATEFUL-RECREATE, K-DS-UPDATE, K-STS-PODMGMT, K-SELECTOR-TEMPLATE (selector ≠ template labels), K-PULLPOLICY (citing security 4j; precedents § 9, § 50)
- pass: `apply --dry-run=server` on kind admits the shape; a two-node rollout with an RWO volume completes (`Recreate` or RWX) instead of `Multi-Attach` until the deadline

### V272. Shutdown timing: rollout under load (`k8s-availability-scan` §7)

- K-SHUTDOWN-PRESTOP (no `preStop` delay on a served workload behind an endpoint-propagating LB); K-SHUTDOWN-GRACE (`preStop + app drain + 5 s > terminationGracePeriodSeconds`, `THR-SHUTDOWN-GRACE`; the drain from devops `deploy-safety-scan` §5 or a code constant, precedents § 46); `exec: [sleep, N]` (unvalidated) vs native `sleep` (GA 1.34, validated, precedents § 61); K-SIDECAR-ORDER (a sidecar that exits before the app drains); workers judged on checkpointing, not `preStop`
- pass: load through the Service during `rollout restart` gives 0 errors (3 runs, within the noise band); a pod deleted mid-request ends with exit 0 or 143, never 137, and the request completes

### V273. Platform SPOF: controller kill on kind (`k8s-availability-scan` §9)

- K-PLATFORM-SPOF: a request-path component installed by a runbook, Makefile or Argo `Application` (precedents § 45), ingress or Gateway controller, CoreDNS customisation, cert-manager webhook, KEDA operator, metrics-server under an HPA, with no replica count or PDB, so it inherits the chart default at the pinned version (unpinned → Unconfirmed, V245); K-INGRESS-RETIRED corroborates (V279)
- pass: with the chart's values at its pinned version on kind, killing one controller pod during load gives 0 5xx; the install sets ≥ 2 replicas and a non-blocking PDB
