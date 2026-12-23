---
name: k8s-audit
description: "Use when asked to audit a running Kubernetes cluster: what is crashing, pending or drifting, which deployed APIs the next upgrade removes, CIS node posture, requests against real use. Live and read-only, on a context the user confirms."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: k8s-audit

This skill reads the **cluster**. Whatever the files can answer belongs to `k8s-render-scan`, `k8s-availability-scan`, `k8s-wiring-scan` and `k8s-api-version-scan`: hand it to them, do not repeat it here.

## Stops

- **Name the context, and wait until the user confirms that exact one in this session.** Then pass it on every command (`kubectl --context=<ctx>`, `pluto --kube-context=<ctx>`, `helm --kube-context <ctx>`), never the current one. Not confirmed: every axis prints `NO-DATA(<ctx>)`, never a pass. One context a run; production apart from staging.
- **Read verbs only**: `get`, `describe`, `top`, `events`, `auth can-i`, `version`. No `exec`, `port-forward`, `apply`, `patch`, `drain`, `scale`, `rollout`, helm writes, or server dry run.
- **Never `kubent`**: it is stale and contacts the current context when run bare.
- Report only. People decide what to change on a live cluster.

## Checks

A finding cites the tool's own line and the context. "Looks too big" is not a finding; `requests.cpu 2, p95 use 0.08 over 7 days` is.

### 1. APIs about to go
Read the control plane's minor first. Outside the three newest minors is a finding by itself, dated from kubernetes.io/releases. Then `pluto detect-helm` and `pluto detect-api-resources`, always with `--target-versions k8s=v<next minor>` (its default is old). Report what is deployed and **not** in the repo's render: a release from a runbook, an object applied by hand. Each controller against its own support table.

### 2. Node posture (CIS)
Read the output of a `kube-bench` Job the platform team runs; never schedule it. Failed control ids with their fix. Leave out what the provider owns, and say so.

### 3. What runs against what was declared
- restarts and the last reason (`OOMKilled` is a memory setting, `Error` is the app)
- `Pending` pods and the scheduler's reason
- a live image or resource block that differs from git, or an object nothing owns; replica counts moved by an autoscaler are expected
- budgets with `disruptionsAllowed: 0` now
- certificates whose renewal failed or that end soon; nodes under pressure

### 4. Use against requests
Requests far too large: p95 use below a quarter of the request for 7 days or more. Use at or above the request. A CPU limit that throttles a served workload (**no** CPU limit is not a finding). Volumes no pod uses. Deployments with no traffic over the window. Both numbers and the window, always; money only from a bill or a dated price page (`/cost-audit`).

A high finding is checked with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 1, § 54 to § 56, § 62; in `/infra-audit --live=<context>` the judge is `@k8s-reviewer`.

## Output

```
K8s audit: context <ctx>, confirmed · control plane v<minor> (<in | out of> support, source and date)
high  <object>: <tool line or field>, <what fails>. Fix: <change>
Handed on: <row → skill>
§1 1 found · §2 UNVERIFIED (kube-bench output not given) · §3 none · §4 NO-DATA(metrics)
```

Each axis is measured and cited, `UNVERIFIED` (tool missing) or `NO-DATA`. A blocking finding needs an owner and a date; a removed API's date is the upgrade.

Neighbours: network and exposure reads `network-exposure-audit`; backups and volume snapshots `dr-audit`; GitOps sync devops `gitops-audit`; the upgrade plan `@kubernetes-architect`.
