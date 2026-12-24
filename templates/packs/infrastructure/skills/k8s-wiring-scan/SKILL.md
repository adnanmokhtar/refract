---
name: k8s-wiring-scan
description: "Use when asked why a Service has no endpoints, a config change never reaches the pods, DNS fails under a network policy, a CronJob overlaps or a role grants nothing, or to check how Kubernetes objects connect before release. Reads the render of each environment."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: k8s-wiring-scan

Every object can be valid alone and still connect to nothing. Schema checkers and scanners pass all of this, because each fault sits **between** two objects.

A candidate is a finding when the environment is **deployed**, the event happens (a config edit, a rotation, a lookup, a tick of the schedule, a pod start), no control covers it, and **both ends are named with their lines**: the object, and what it should reach. Never join across environments: a dev Service does not serve a production Deployment.

## Run it

`SCAN=<k8s-render-scan's folder> bash scripts/k8s-wiring-scan.sh <root>` from this skill's folder. The first column is the class; a `read:` row is a question to answer in the files.

Without Bash: read base and overlays together. **Take each object in turn and follow every name it holds**: selector to pod labels, `targetPort` to a declared port, `configMapRef` and `secretRef` to an object, `serviceAccountName`, `roleRef`, backend, parent gateway, namespace. Then take each network policy and list the pods it isolates.

## Classes

### 1. Config that never arrives
- a ConfigMap or Secret read through `envFrom`, `env` or a mount, with a fixed name and no checksum annotation, hashed name or Reloader: running pods keep the old values
- a `subPath` file, which never updates
- a Secret refreshed by External Secrets or a rotation runbook while pods read it as env

Safe: `immutable` with a versioned name; Reloader **when the target cluster installs it**; an app that re-reads its mounted directory. A hand-bumped revision annotation is half a control: low, unless the config is something people change in an emergency (a blocklist, a switch, a rate limit). Medium.

### 2. Services and routes
A selector no pod carries; a named `targetPort` no container declares (**ask it even when the selector is wrong too**); an Ingress or Route to a missing Service or port; a container with no image; a route whose gateway does not allow its namespace, or a cross-namespace backend with no `ReferenceGrant`. Safe: a Service with no selector on purpose (external database); a numeric port with no `ports:` entry; a backend another chart installs, once you cite that line. High on a served production path.

### 3. Network policy
A pod is isolated for egress when any policy that selects it lists `Egress`. Then ask **each isolated workload**: is port 53 open on **UDP** (missing: high) and TCP (low), to the cluster's real DNS pods? Is every host its config names (database, cache, storage, telemetry) allowed? A rule with no `protocol` means TCP only. The fix lands in the policy, so cite its line too. How wide a rule is belongs to security.

### 4. Namespaces and size
A namespace nothing creates before the first apply (medium). Look in the render, Argo's `CreateNamespace=true`, a `--create-namespace` line, a runbook. A ConfigMap or Secret over 1 MiB (high); near it (low).

### 5. Jobs and CronJobs
Ask what happens **if one run happens twice**: money, mail and outside writes are high, a report is low.
- `concurrencyPolicy` unset (Allow), no `activeDeadlineSeconds`: a slow run overlaps the next, or hangs for ever
- no `startingDeadlineSeconds`; no `timeZone` when the hour matters to people
- `CRON_TZ=` inside the schedule: rejected (high)
- `backoffLimit` (default 6) above `THR-RES-RETRY` on a run with side effects

No `ttlSecondsAfterFinished` and history limits are noise. Medium by default.

### 6. Identity
A `serviceAccountName` that does not exist: no pod starts. A binding whose role lives in another namespace or is missing. A controller or leader election with no verbs on `leases`; first check it uses the Kubernetes lock and not a database. `automountServiceAccountToken: false` on code that calls the API. The verbs a controller needs come from its docs at the **pinned** version; no pin: Unconfirmed. High. A grant that is too wide belongs to security.

## Prove it

Shapes: [`k8s-wiring-and-versions.md`](../../../../snippets/proof-oracles/k8s-wiring-and-versions.md) V274 to V278. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 3, § 7, § 10, § 13, § 43, § 45, § 51.

- In files: the two ends, each with its line.
- On a **scratch** kind cluster this run made, `--kubeconfig "$SCAN/kind.kubeconfig"` on every call: endpoints appear (§2); `nslookup` fails, then passes (§3); two active Jobs, then one (§5); `auth can-i --as=` says no, then yes (§6). Never the user's context. None: Unconfirmed with the command.
- A high finding is read again by `@k8s-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

One step down on a deployed non-production environment; Hardening when nothing deploys it.

Neighbours: failed renders, patches that do nothing, a phantom container under Kustomize `k8s-render-scan`; replicas, probes, shutdown `k8s-availability-scan`; schema and admission `k8s-api-version-scan`; a deploy that runs before its migration Job devops `deploy-safety-scan`; proxy behaviour `edge-reliability-scan`; policy width, wide roles, secrets security `iac-scan` §3 (without it: `security-class (owner pack not installed)`); live endpoints `k8s-audit`.

## Output

```
<source file:line>  high  §2 K-SVC-SELECTOR  <kind/name, env>: <what it points at (file:line)>, <what fails>. Fix: <change>. Proof: <trace | cluster result | unconfirmed: command>
§1 1 found · §2 none · … · blocked: <env, why> · not run: <why>
```

Cite the source, not the render. All six classes get a state.
