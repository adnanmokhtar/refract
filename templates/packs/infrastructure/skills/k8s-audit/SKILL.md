---
name: k8s-audit
description: "Audits a running Kubernetes cluster on a context the user confirms: crashing or pending pods, drift, deployed APIs the next upgrade removes, CIS node posture, requests against real use. Live, read-only. Not manifests in the repo (k8s-render-scan)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# k8s-audit

Reads the **cluster**. What the files can answer goes to `k8s-render-scan`, `k8s-availability-scan`, `k8s-wiring-scan` and `k8s-api-version-scan`; do not repeat it.

## Stops

- **Name the context, and wait until the user confirms that exact one in this session.** Then pass it on every command (`kubectl --context=<ctx>`, `pluto --kube-context=<ctx>`, `helm --kube-context <ctx>`), never the current one. Not confirmed: every axis prints `NO-DATA(<ctx>)`, never a pass. One context a run; production apart from staging.
- **Read verbs only**: `get`, `describe`, `top`, `events`, `auth can-i`, `version`. No `exec`, `port-forward`, `apply`, `patch`, `drain`, `scale`, `rollout`, helm writes, or server dry run.
- **Never `kubent`**: stale, and run bare it contacts the current context.
- Report only. People decide what to change on a live cluster.

## Checks

A finding cites the tool's own line and the context: `requests.cpu 2, p95 use 0.08 over 7 days`, never "looks too big".

1. **APIs about to go.** The control plane's minor first; outside the three newest is a finding by itself, dated from kubernetes.io/releases. Then `pluto detect-helm` and `pluto detect-api-resources`, always with `--target-versions k8s=v<next minor>` (its default is old). What is deployed and **not** in the repo's render: a runbook's release, an object applied by hand. Each controller against its own support table.
2. **Node posture (CIS).** The output of a `kube-bench` Job the platform team runs; never schedule it. Failed control ids with their fix; leave out what the provider owns, and say so.
3. **What runs against what was declared.** Restarts and the last reason (`OOMKilled` is a memory setting, `Error` is the app); `Pending` and the scheduler's reason; an image or resource block that differs from git, or an object nothing owns (counts an autoscaler moved are expected); budgets with `disruptionsAllowed: 0` now; certificates failing renewal or near their end; nodes under pressure.
4. **Use against requests.** p95 below a quarter of the request for 7 days or more; use at or above the request; a CPU limit that throttles a served workload (**no** CPU limit is not a finding); volumes no pod uses; Deployments with no traffic. Both numbers and the window, always. Money only from a bill or a dated price page (`/cost-audit`).

A high finding is checked with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 1, § 54 to § 56, § 62; in `/infra-audit --live=<context>` the judge is `@k8s-reviewer`.

## Output

```
K8s audit: context <ctx>, confirmed · control plane v<minor> (<in | out of> support, source and date)
high  <object>: <tool line or field>, <what fails>. Fix: <change>
Handed on: <row → skill>
§1 1 found · §2 UNVERIFIED (kube-bench output not given) · §3 none · §4 NO-DATA(metrics)
```

Each axis is measured and cited, `UNVERIFIED` (tool missing) or `NO-DATA`. A blocking finding needs an owner and a date; a removed API's date is the upgrade.

Neighbours: exposure `network-exposure-audit`; backups `dr-audit`; GitOps sync devops `gitops-audit`; the upgrade plan `@kubernetes-architect`.
