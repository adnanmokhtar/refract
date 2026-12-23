---
name: k8s-render-scan
description: "Use when asked what really reaches the cluster, why an overlay patch or Helm value does nothing, or to check charts, Kustomize overlays, Argo CD or Flux specs, or a selector change before a merge. Renders every environment offline; the other Kubernetes scans read its output."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: k8s-render-scan

A cluster runs the render, not the source. A patch whose target does not exist applies nothing and exits 0; a misspelt Helm key is dropped in silence. This skill renders every environment, then finds the faults of the rendering itself.

A candidate is a finding when the environment is **deployed** (an Argo or Flux target, a deploy job, a runbook line), the next sync, upgrade or edit triggers it, and no control handles it. Cite the **source** `file:line`, the environment that shows it and what deploys that environment.

## 0. Render first (every Kubernetes scan needs it)

```bash
SCAN="$(mktemp -d "${TMPDIR:-/tmp}/k8s.XXXXXX")"
bash scripts/render.sh <root> --out="$SCAN" --kube-version=<target minor>     # from this skill's folder
```

Installed path: `.claude/skills/k8s-render-scan/scripts/render.sh`. It is offline, writes nothing in the repo, and never fetches a remote base unless the user agrees to `--allow-remote`. It needs kustomize or kubectl, helm for charts, jq; with no yq, `scripts/render-json.sh` writes the JSON (ruby or PyYAML).

| Output | Holds |
|---|---|
| `render-<env>.yaml`, `render-<env>.json` | each environment as it would apply; the JSON names each object's source in `__src` |
| `render-ledger.tsv`, `render.err` | exit code and object count per root; what the renderers said |
| `inventory-platform.tsv` | every helm and kubectl install line in runbooks, scripts and CI, with its version or `UNPINNED` |
| `cd-targets.tsv` | Argo and Flux objects and the environment each deploys |
| `embedded/` | proxy configs found inside YAML |
| `canary.yaml` | two objects any other tool must read; if it does not report the first as an error, it skipped yours too |

**A deployed environment that does not render is a high finding** (the deploy cannot happen), unless the failure is this run's own: a missing tool or a remote base. Everything else about that environment is `blocked (render failed: <env>)`.

## Run it

`SCAN=<folder> bash scripts/k8s-render-scan.sh <root>`. The number that opens a group is the class.

Without Bash: read each overlay **with its base**, each values file with its templates. For every patch find its target by kind and name; for every values key find the template that reads it; for every environment write what changes from the base.

## Classes

### 1. Helm values nobody reads
A key in a deployed values file that no template reads (a typo such as `resource:` for `resources:`), or a template key no deployed file sets, so the field vanishes. Safe: keys a dependency, `tpl`, `index` or a library chart reads. `helm lint --strict` passes the typo; `values.schema.json` with `additionalProperties: false` stops it. Medium; high for resources, replicas, probes or security context.

### 2. Helm behaviour
`replicas` rendered while an autoscaler owns the count (high: Helm 4 fails the upgrade, Helm 3 resets it); `lookup` (empty under `helm template` and Argo); CRDs in `crds/` (installed once, never upgraded); a hook Job with no delete policy; `--atomic` or `--force`, renamed in Helm 4. Medium. An image or host value with no `required`: low.

### 3. Kustomize
- a patch whose target does not exist, so the render is the same with and without it: high
- a patch that names a container the base does not have: a second container with no image: high
- `commonLabels` or `includeSelectors: true` on a deployed base: it rewrites selectors
- `disableNameSuffixHash: true` with nothing else that restarts the pods
- a name prefix with the old Service name still inside a string or URL
- `replicas` on an autoscaled object in an overlay

Medium for the last four.

### 4. Argo and Flux
`selfHeal` over a manifest that renders `replicas` beside an autoscaler, with no `RespectIgnoreDifferences=true` (`ignoreDifferences` alone still resets it): high. `prune: true` over claims, namespaces or StatefulSets with no `Prune=false`: high. CRDs, namespaces or migration Jobs with no sync wave; an ignore rule over all of `/spec`: medium. ApplicationSets are not expanded: Unconfirmed.

### 5. A selector that changed
A deployed workload's `spec.selector` differs from the base branch: the apply is refused after the Service has already moved. High. Not for a first deploy. Set `BASE=<ref>` when the branch is not cut from `origin/main`.

## Prove it

Shapes: [`k8s-render.md`](../../../../snippets/proof-oracles/k8s-render.md) V262 to V266. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 6, § 7, § 12 to § 14, § 45, § 47, § 53, § 60, § 63.

- The render itself: with and without the patch, with the key corrected, base against head. On copies under `$SCAN`, never the repo.
- Upgrade twice, or apply base then head, on a **scratch** kind cluster with `--kubeconfig "$SCAN/kind.kubeconfig"`. Never the user's context, and never `--dry-run=server` against it. None: Unconfirmed with the command.
- Read the Helm major, the Kubernetes minor and the Argo version from files; not found: Unconfirmed.
- A high finding is read again by `@k8s-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: budgets, probes, autoscaler shape `k8s-availability-scan`; ports, config, policies, Jobs `k8s-wiring-scan`; removed APIs, schema, admission `k8s-api-version-scan`; chart pins `iac-state-scan` §3; proxy configs `edge-reliability-scan`; live drift devops `gitops-audit`; privilege and secrets security `iac-scan`. Helmfile, cdk8s, Jsonnet and Timoni: run the project's own render on a copy, else `blocked (no renderer)`.

## Output

```
render: <n> environments, <n> objects, failed: <env and why | none>
<source file:line>  high  §3 K-KZ-PATCH-NOOP  <env, deployed by file:line>: <what the author expected, what applies>. Fix: <change>. Proof: <render diff | unconfirmed: command>
§1 none · §2 1 found · … · blocked: <why> · not run: <why>
```

"Render clean" needs the ledger line and every class's state.
