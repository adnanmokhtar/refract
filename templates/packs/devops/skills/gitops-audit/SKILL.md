---
name: gitops-audit
description: "Checks a GitOps setup (Argo CD, Flux, Fleet) for whether git still describes the cluster: scripts and CI steps that change what a controller owns, suspended syncs, drift nobody is told about. Not the controller's settings (k8s-render-scan)."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: gitops-audit

Find what changes the cluster past git. It lives in scripts and CI files, not in the manifests. Read-only.

**About 40 files or fewer: read every controller object, then every script, Makefile and CI file with `kubectl`, `helm`, `argocd` or `flux`, and match namespaces.** Larger: `bash <this skill's folder>/scripts/gitops-audit.sh <root>`. `0` one `CD` row per controller object; `1` each writing command: `MANAGED`, `controller-ns`, `unmanaged`, `dry-run`, `unknown` (a variable namespace: read the caller); `3` targets that do not heal themselves; `routed` is other owners'. A `kustomize.config.k8s.io` file is a build file, not a Flux object. No controller: every class is `N/A`.

A finding needs a controller that **renders that object** in that namespace, a command that really runs there (not a kind cluster, not a dry run), and nothing that makes it right (a commit to git, an ignored field).

## Classes (the number is the §)

1. **Changes past the controller** (high on production, medium elsewhere). `kubectl scale`, `set image`, `apply`, `edit` or `helm upgrade` in an owned namespace; `argocd app set` or `sync --local`; `flux suspend` with no resume on **every** exit path. `selfHeal` off: git stops describing production. On: the hotfix disappears within minutes. Say which. Safe: the controller's own install, `argocd app sync` with no override, CI that only commits, a one-off `create job` or `debug` (a note). V290.
2. **Live drift** (medium to high): out of sync on a field that changes behaviour, shown by the controller's own diff. A field an autoscaler owns is not drift. No named context: `NO-DATA(controller)` with the command, never "probably drifted".
3. **Drift nobody sees** (medium): `selfHeal` off or manual sync, and no alert on out-of-sync. The alert may live in a platform repository: ask. Never advise turning `selfHeal` on while the target is out of sync: bring git and the cluster together first.

## Prove it

The command's line and the controller object's line. Live, read-only, only on a context the user names, never the default: `argocd app diff <app>`, `flux diff kustomization <name> --path <dir>`. [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps V290, § Infrastructure V266. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 23, § 24, § 52.

Not here: the controller's own settings (`k8s-render-scan` §4; a missing `allowEmpty` is the safe default, `allowEmpty: true` on a pruning target is the fault), a committed Secret (security), a deploy no controller owns (`deploy-safety-scan`). Without the owner, list the row tagged `(owner pack <x> not installed)`. Removing a production command from a script is the user's decision.

## Output

```
<file:line>  high  §1 past the controller  <command, the object that owns it with its line, what happens to the change>. Fix: <commit where>. Proof: <read | diff>
§1 1 found · §2 NO-DATA(controller) · §3 none · routed: <n>
```

A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
