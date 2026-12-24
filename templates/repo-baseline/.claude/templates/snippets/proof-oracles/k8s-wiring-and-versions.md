# Proof oracles: infrastructure, Kubernetes wiring and API versions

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

### V274. Config propagation: edit on kind (`k8s-wiring-scan` §1)

- **Proof**: A ConfigMap edit leaves `generation` and pod UIDs unchanged before the fix; subPath stale
- K-CONFIG-ROLL: a ConfigMap or Secret consumed with no checksum annotation, Reloader, hash suffix or `immutable` + versioned name (precedents § 13); a hand-bumped `*-revision` annotation is partial (precedents § 43); K-SUBPATH (a `subPath` mount never updates); K-ENV-SECRET-ROTATE (env from a rotated Secret); an embedded proxy config without `--watch` or a reload hook
- pass: on kind, editing the source and re-applying the render rolls the pods (template hash changes); a directory mount shows the new value; no subPath mount holds config that changes

### V275. Service and endpoints: EndpointSlice (`k8s-wiring-scan` §2, §4)

- K-SVC-SELECTOR (matches no pod; `matchExpressions`), -PORT (named `targetPort` absent on the container, numeric mismatch), K-IMAGE-MISSING, K-INGRESS-BACKEND (Service or port absent), HTTPRoute `parentRefs` / `allowedRoutes` / `ResolvedRefs`; selector-less Services; same namespace only (absent = the release or kustomize namespace)
- K-NS-MISSING (an object in a namespace nothing creates and the platform does not own); K-CM-SIZE (a ConfigMap over 1 MiB)
- pass: every Service's EndpointSlice has ≥ 1 ready endpoint on the named port on kind; every namespace exists before its objects; HTTPRoute status shows `Accepted` and `ResolvedRefs` True

### V276. NP DNS and paths (N5): nslookup on kind (`k8s-wiring-scan` §3)

- K-NP-DNS: an egress policy with no UDP **and** TCP 53 allow to kube-dns (label as the cluster names it); NodeLocal DNSCache at `169.254.20.10` needing an ipBlock; CoreDNS in another namespace; Cilium / Calico / VPC CNI semantics
- an egress policy that omits a dependency the app's config names (DB / Redis host:port from the deploy config, the OTLP endpoint, IMDS / STS for a pod that needs them): read, not grep
- policy width is security 4k
- pass: on kind with a policy-enforcing CNI, `nslookup kubernetes.default` answers under the policy, and a connection to each configured dependency succeeds

### V277. Jobs and CronJobs: schedule overlap (`k8s-wiring-scan` §5)

- K-CRON (`concurrencyPolicy: Allow` default on a non-idempotent job; `startingDeadlineSeconds` unset; no `activeDeadlineSeconds`), K-JOB (`backoffLimit` default 6 on a side-effect job), K-CRON-TZ (`CRON_TZ=` in `schedule` is rejected; `timeZone` GA 1.27), K-JOB-RESTART; CronJob-owned Job TTL is precedents § 10
- pass: on kind, a `*/1` schedule with a 90 s job never has two active Jobs (`Forbid`), and a failing Job stops within its deadline

### V278. RBAC wiring: can-i on kind (`k8s-wiring-scan` §6)

- `serviceAccountName` with no rendered ServiceAccount and no platform owner; a RoleBinding or ClusterRoleBinding whose `roleRef` or subject is absent; a binding to a Role in another namespace; `automountServiceAccountToken: false` on a workload whose code or image calls the API (client-go, `@kubernetes/client-node`, the `kubernetes` Python client, a controller image); a controller or collector Role missing a verb its docs require at its pinned version
- privilege breadth (wildcards, `cluster-admin`, `escalate` / `bind` / `impersonate`, cluster-wide `secrets`, `pods/exec`, `nodes/proxy`, token automount on a non-API workload, default-SA use) is security's
- pass: `kubectl auth can-i <verb> <resource> --as=system:serviceaccount:<ns>:<sa>` on kind with the rendered RBAC answers `yes` for every verb the workload needs

### V279. Target minor: render + dry-run at both ends (`k8s-api-version-scan` §1, §4)

- K-API-REMOVED at the oldest and newest target minor (`policy/v1beta1` PDB and `batch/v1beta1` CronJob 1.25, `autoscaling/v2beta2` HPA 1.26, `networking.k8s.io/v1beta1` Ingress 1.22); a `Capabilities` guard (precedents § 12); Helm `--api-versions` in CI
- support status: the target minor outside the supported window (1.34 EOL 2026-10-27, precedents § 62); K-INGRESS-RETIRED (an ingress-nginx image or chart in the platform inventory); cert-manager, KEDA, Argo CD and Flux minors past their support
- pass: render + kubeconform + `apply --dry-run=server` on kind node images of the oldest and newest minor are clean, and pluto `--target-versions` reports 0 with the canary flagged

### V280. Schema + CRDs: strict validation (`k8s-api-version-scan` §2)

- core kinds and CRDs: PrometheusRule, ServiceMonitor, PodMonitor, KEDA ScaledObject, cert-manager Certificate / ClusterIssuer, Gateway API HTTPRoute, Argo Application / Rollout, Flux kinds; YAML-1.1 coercion (`name: n` → `"false"`, `on`, `yes`); a CRD missing from the catalog (NOT-RUN for that kind, never skipped)
- PromQL content is observability `alert-rule-lint`
- pass: `kubeconform -strict` with the CRDs catalog reads every rendered object (count matches the render ledger), reports the canaries, and finds 0 invalid

### V281. Admission rejection: dry-run with policies (`k8s-api-version-scan` §3)

- K-PSA-LABELS: a namespace `enforce: restricted` (or `baseline`) whose own workloads violate it; the repo's Kyverno / ValidatingAdmissionPolicy / Gatekeeper policies applied offline (`kyverno apply --resource`; one unmappable GVK aborts the run → NOT-RUN); a weak enforce level is security's
- pass: `apply --dry-run=server` on kind with the namespace labels and the repo's policies installed admits every workload, and `kyverno apply` reports 0 failures on a run that read every resource
