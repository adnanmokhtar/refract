---
name: gitops-audit
description: "Use when asked to review or check a GitOps setup (Argo CD, Flux, Fleet), or whether git still describes the cluster. Finds scripts and CI steps that change what a controller owns, reconciliation suspended and never resumed, drift nobody is told about."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: gitops-audit

Under a GitOps controller, git is the only way a change reaches the cluster. The exceptions are small and live in scripts and CI files, not in the manifests.

A candidate is a finding when a controller **owns the target** (an Application, Kustomization or HelmRelease deploys that namespace and renders that object), the command really runs there (not a kind cluster, not a dry run), and nothing makes it right (it commits to git, or the controller is told to ignore that field).

## Run it

`bash scripts/gitops-audit.sh <root>` from this skill's folder. `0` one `CD` row per controller object: namespace, `automated`, `selfHeal`, `prune`, path. `1` each writing command: `MANAGED`, `controller-ns`, `unmanaged`, `dry-run`, `unknown` (a variable namespace: read the caller). `3` targets that do not heal themselves, and any alert on drift. `routed` rows are other owners'. A `kustomize.config.k8s.io` file is a build file, not a Flux object. No controller: every class is `N/A`.

Without Bash: read every controller object, then every script, Makefile and CI file with `kubectl`, `helm`, `argocd` or `flux`, and match namespaces.

## Classes

### 1. Changes past the controller
`kubectl scale`, `set image`, `apply`, `edit` or `helm upgrade` in a namespace a controller owns; `argocd app set` or `sync --local`; `flux suspend` with no resume on **every** exit path. With `selfHeal` off, git stops describing production. With it on, the hotfix disappears within minutes. Say which. Fine: the controller's own install; `argocd app sync` with no override; CI that only commits; a one-off `create job` or `debug` (a note). V290. High on production, medium elsewhere.

### 2. Live drift
A production target out of sync or degraded on a field that changes behaviour, shown by the controller's own diff. A field an autoscaler owns is not drift. Without a named context: `NO-DATA(controller)` with the command. "Probably drifted" is never a finding. Medium to high.

### 3. Drift nobody sees
`selfHeal` off or manual sync, and no alert on out-of-sync. The alert may live in a platform repository: ask, do not assume. Do not advise turning `selfHeal` on while the target is out of sync: bring git and the cluster together first. Medium.

## Prove it

Static: the command's line and the controller object's line. Live, read-only, only on a context the user names: `argocd app diff <app>`, `flux diff kustomization <name> --path <dir>`. Never the default context. [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps V290, § Infrastructure V266. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 23, § 24.

Not this skill: the controller's own settings (`k8s-render-scan` §4; `allowEmpty` missing is the safe default, `allowEmpty: true` on a pruning target is the fault), a committed Secret (security), a deploy no controller owns (`deploy-safety-scan`). Without the owner, list the row tagged `(owner pack <x> not installed)`.

A high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). Removing a production command from a script is the user's decision.

## Output

```
<file:line>  high  §1 past the controller  <command, the object that owns it with its line, what happens to the change>. Fix: <commit where>. Proof: <read | diff>
§1 1 found · §2 NO-DATA(controller) · §3 none · routed: <n>
```
