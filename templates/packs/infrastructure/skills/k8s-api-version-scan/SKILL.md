---
name: k8s-api-version-scan
description: "Checks that Kubernetes manifests survive the next upgrade: removed APIs, objects that fail their schema, CRD typos, pods refused at admission, versions and controllers out of support. For an upgrade or a release. Not the live cluster (k8s-audit)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# k8s-api-version-scan

"The schema check is green" often means the checker skipped the object. For each rendered environment **at the Kubernetes minor written in the files**: is every API served, every object valid, every pod admitted, and the version still supported?

**Find the minor first**: the cluster-create line in a runbook, `cluster_version` in IaC, `kubeVersion` in the chart, `--kube-version` in CI, a kind node image. Several clusters: check the oldest and the newest. None found: §1, §2 and §4 are Unconfirmed. Never assume "latest".

A finding needs a **deployed** environment, a minor that makes it true, no control (a `Capabilities` guard the render takes, a policy in `warn` or `Audit`), and proof that **the tool really read the object**: count objects, never trust an exit code.

## Run it

`SCAN=<k8s-render-scan's folder> TARGET=<oldest>,<newest> bash scripts/k8s-api-version-scan.sh <root>` from this skill's folder. `FETCH=1` downloads the schemas it needs, at pinned commits, into `$SCAN`. The underlying tool also runs alone: `scripts/apiversion.sh "$SCAN" --target=<minor>`. `NOT-RUN` rows name the missing tool.

Without Bash: read `apiVersion` and `kind` of **every** object, chart templates and CRs included, against the table; then each CR's fields with its CRD; then each namespace's `enforce` label with its pods.

| Removed in | API |
|---|---|
| 1.16 | Deployment, DaemonSet, ReplicaSet in `extensions/v1beta1`, `apps/v1beta1`, `apps/v1beta2` |
| 1.22 | Ingress `v1beta1`, CRD `v1beta1`, webhook configs `v1beta1`, RBAC `v1beta1` |
| 1.25 | PodDisruptionBudget, CronJob and EndpointSlice `v1beta1`, PodSecurityPolicy, HPA `v2beta1` |
| 1.26, 1.27 | HPA `v2beta2`; CSIStorageCapacity `v1beta1` |
| 1.29, 1.32 | FlowSchema `v1beta2`; `v1beta3` |

## Classes

- **§1 APIs the target does not serve** (**blocker** at the running minor, high when only the next one breaks, low when merely deprecated). A removed **field** is Unconfirmed until a dry run on that minor rejects it.
- **§2 Objects that are not valid** (high in production): a misspelt field in a CR or a core object, which the API server drops in silence; a wrong type; an unquoted `y`, `n`, `yes`, `no`, `on` or `off` meant as text. A kind with no schema is `NOT-RUN` for that kind, not clean. Queries inside a PrometheusRule: observability `alert-rule-lint`.
- **§3 Pods the cluster will refuse** (**blocker** in production). **Take each namespace with an `enforce` label and check every pod in it**; look for the label in runbooks too. `baseline` refuses privileged, host namespaces, `hostPath`, `hostPort`. `restricted` also needs `allowPrivilegeEscalation: false`, `runAsNonRoot: true`, `drop: [ALL]` and a seccomp profile. The same for an enforcing Kyverno policy or a `Deny` binding. The other way round, on Kyverno 1.20 and later a `kyverno.io` `ClusterPolicy` or `Policy` enforces **nothing** (high: `admission-policy` §1). Whether a level is strong enough is security's.
- **§4 Out of support**: the cluster's minor past its end date (high) or within 90 days of it (medium); a retired controller on the request path, such as `ingress-nginx`, retired in March 2026 (high; development only: low). Cite the date's source and when you read it, never memory. Controllers are judged only when pinned.

One step down on a deployed non-production environment; Hardening when nothing deploys it.

## Proof

Shapes: [`k8s-wiring-and-versions.md`](../../../../snippets/proof-oracles/k8s-wiring-and-versions.md) V279 to V281. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 7, § 12, § 53 to § 56, § 62.

- `kubeconform -strict` must read every rendered object plus the two canaries, and report both. **Never** `-ignore-missing-schemas`: it skips removed APIs and exits 0.
- `pluto` always with `--target-versions`. **Never `kubent`** (stale, and it contacts the current cluster), never `pluto detect-helm` here.
- `kyverno apply` offline: read the report's summary, not the exit code.
- A server dry run only on a **scratch** kind cluster of that minor, with `--kubeconfig "$SCAN/kind.kubeconfig"`. None: Unconfirmed with the command.
- A blocker or high finding is read again by `@k8s-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: an unpinned chart `iac-state-scan` §3; the strength of a Pod Security level security `iac-scan`.

## Output

```
target: <minor(s)>, read at <file:line> · read <n> of <n> objects · canaries <both caught | not>
<source file:line>  blocker  §1 K-API-REMOVED  <kind/name, env>: <api>, removed in <minor>. Fix: <new api>. Proof: <tool row | trace | unconfirmed: command>
§1 1 found · §2 not run: <tool, kinds> · …
```

All four classes get a state.
