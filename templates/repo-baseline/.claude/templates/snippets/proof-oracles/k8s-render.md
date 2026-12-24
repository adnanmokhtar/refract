# Proof oracles: infrastructure, Kubernetes rendering and pod templates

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

## Render ledger

```bash
bash k8s-render-scan/scripts/render.sh . --out="$SCAN" --kube-version="$TARGET_MINOR"
bash k8s-render-scan/scripts/render-json.sh "$SCAN"     # the JSON the last three read, when yq is absent
kubeconform -strict -summary -output json -kubernetes-version "$TARGET_MINOR" \
  -schema-location default -schema-location '<CRDs-catalog URL>' "$SCAN/render-prod.yaml" "$SCAN/canary.yaml"
pluto detect-files -d "$SCAN" -o json --target-versions "k8s=v$TARGET_MINOR"
bash k8s-availability-scan/scripts/availability.sh "$SCAN" --repo=.      # § 1–§ 9 class rows, every env
bash k8s-wiring-scan/scripts/wiring.sh "$SCAN" --repo=.                  # § 1–§ 6
bash k8s-api-version-scan/scripts/apiversion.sh "$SCAN" --target="$TARGET_MINOR"
```

**Fails first** means the class row prints for the cited object before the fix and is gone after it,
in every environment's render. Never `-ignore-missing-schemas` for core groups: it turns a removed
API into `skipped`, exit 0.

## Class variants

### V262. Render matrix (+ Helm values xref): render + validate (`k8s-render-scan` §0–§2)

- every `values-<env>.yaml` and CI `--set`; subchart values; `Capabilities` branches at the oldest and newest target `--kube-version` (precedents § 12); hooks; `crds/`; library charts; `tpl` strings
- every overlay over its base; Argo `valueFiles` / `parameters` / in-Application patches; Flux `postBuild.substitute`, `HelmRelease.spec.values`
- K-HELM-VALUE-UNUSED / -UNDEFINED (rows `1a`, `1b` of `k8s-render-scan.sh`); K-HELM-LOOKUP (empty offline and under Argo); -CRDS; -HOOK-DELETE; -REQUIRED
- pass: every env renders with exit 0 and an empty `render.err` for the class, kubeconform reads every object, and a `values.schema.json` with `additionalProperties: false` makes `helm lint --strict` fail on a typo key

### V263. Patch no-op and phantom: render diff (`k8s-render-scan` §3)

- K-KZ-PATCH-NOOP: a strategic-merge or JSON6902 patch whose `target` (name, label, kind) or path matches nothing; K-KZ-PHANTOM: an SMP naming a container that does not exist (K-IMAGE-MISSING corroborates); -NAMEPREFIX references not rewritten; -HASH generators referenced by a literal name; -COMMONLABELS (deprecated, rewrites selectors); `components`; a remote base by an unpinned ref
- pass: `k8s-render-scan.sh` prints no `3d` or `3e` row, and the render with and without each patch differs exactly where the patch intends

### V264. SSA / upgrade twice: kind (`k8s-render-scan` §2)

- K-HELM-REPLICAS: a chart that renders `replicas` for an HPA or KEDA target; K-HELM-SSA under Helm 4 server-side apply; K-HELM-FLAGS: `--atomic` / `--force` in CI under Helm 4 (`--rollback-on-failure`, `--force-replace`, `--wait` strategies)
- pass: `helm upgrade` twice on kind (Helm major as CI runs it) exits 0, and the HPA-set replica count survives both

### V265. Selector mutation: base then head on kind (`k8s-render-scan` §5)

- `spec.selector` changed base → head on a Deployment, StatefulSet, DaemonSet or Job, through a label helper, `commonLabels`, a chart `fullname` change or a rename; a Service selector changed in the same apply (non-atomic: the Service moves, the workload is rejected)
- pass: apply the base render, then the head render, on kind: no `field is immutable` error, and the Service's EndpointSlice stays non-empty throughout

### V266. GitOps spec: diff on scratch (`k8s-render-scan` §4)

- K-GITOPS-REPLICAS (`selfHeal` × an HPA or KEDA target with `replicas`; precedents § 14); -PRUNE (prune off with deleted objects, or on with shared objects); -WAVES (a dependency synced before its CRD or namespace); -IGNORE-WIDE (`ignoreDifferences` over a whole kind or `/spec`)
- live reconciliation drift is devops `gitops-audit`
- pass: `argocd app diff` / `flux diff` on a scratch cluster show no reset of autoscaler-owned fields and the intended prune and order; with no scratch controller, the static two-ended trace (the Application spec and the controller's default at its pinned version)

### V267. Pod-template classes (+ StatefulSet): class rows + dry-run (`k8s-availability-scan` §1, §2, §8)

- every template: Deployment, StatefulSet, DaemonSet, Job, CronJob `jobTemplate.spec.template`, Argo Rollout (`template` or `workloadRef`), bare Pod; every container, not `[0]`; initContainers and native sidecars (`restartPolicy: Always`); ephemeral containers excluded
- K-RES-MISSING (CPU request, memory request, memory limit: no CPU-limit row, precedents § 1), K-MEM-OVERCOMMIT, K-QUOTA-SHAPE, K-PRIORITY; K-PROBE-SAME, -READINESS-MISSING, -STARTUP, -EXEC-TIMEOUT (default timeout 1 s), -GRPC, -JOB (precedents § 3); a liveness path on a dependency prints `route → performance request-path-scan §15`
- StatefulSet: K-STS-SVC (`serviceName` without a headless Service), -VCT [K?: mutability on 1.35+], -PVC-RETENTION
- a fleet-wide shape (memory limit = 2–4 × request on every workload) is one finding with N sites, fixed at the base or chart helper
- pass: `k8s-availability-scan/scripts/availability.sh` prints no row for the class on any env's render, and `apply --dry-run=server` on kind admits every template
