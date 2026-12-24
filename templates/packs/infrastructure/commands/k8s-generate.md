---
description: "Use to write the Kubernetes manifests or Helm chart for one service (Deployment, Service, Ingress or HTTPRoute, autoscaler, budget, NetworkPolicy, ServiceAccount), copying the repository's closest service and checked on the render. Not for a review (/infra-audit) or a new environment (/provision-tier)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /k8s-generate <service>

**The closest service already in the repository is the convention.** Copy its labels, probe shape, resource style, security context, spread, annotations and policy shape. A difference is allowed only for the kind of service, with a comment: `# diverges from <sibling>: <reason>`.

No sibling: this one becomes the model. Ask for one to copy or a yes, as the project's `askPolicy` says ([`ask-policy.md`](../../../snippets/ask-policy.md)); `@infra-architect` reads it before it is written.

## 1. Facts

Name, image, ports, env, floor and ceiling, CPU request, memory request and limit, public or not, domain. What it calls, for the egress rules. How long its shutdown drain takes, **from the code**. The target Kubernetes minor **from a file**. Ask once for what is missing. Helm when the repository has `charts/`, else plain manifests or its overlays.

## 2. Who writes

`@platform-engineer` writes the files, once, with a [brief](../../../snippets/delegation-brief.md): the facts, the sibling, the paths and § 3 by name. Later findings go back to it. Not installed: print `HANDOFF UNROUTED (devops not installed) — @platform-engineer; written by the main session` and write them yourself.

## 3. What it must hold

Stop, do not write, when one of these fails:

1. **Labels:** the sibling's full set on every object.
2. **Probes:** readiness on what serves; liveness that checks only the process; startup when it starts slowly.
3. **Resources:** CPU request, memory request and memory limit on **every** container, init and sidecar too; memory limit equal to the request. **No CPU limit** by default: it slows a server while the node idles.
4. **Security context:** non-root, read-only root filesystem with an `emptyDir` for scratch, no privilege escalation, all capabilities dropped, seccomp default. No privileged, host network, host PID or `hostPath`.
5. **Floor and budget** (`THR-K8S-PROD-FLOOR`): a served production workload has 2 or more. Budget `maxUnavailable: 1`. **Never a budget on a floor of 1.** The floor is the autoscaler's when there is one.
6. **Autoscaler:** a written maximum (`THR-SCALE-CEILING`) with its cost ceiling in a comment (`# worst case: 10 pods × (500m, 512Mi)`); **no `replicas`** in the Deployment. Scale on CPU or on the real bottleneck, not on memory, unless a comment says why.
7. **Rollout and shutdown:** `maxUnavailable: 0`, `maxSurge: 25%`, history 5; preStop + drain + 5 s within the grace period (`THR-SHUTDOWN-GRACE`). Spread over hosts, and zones only where they exist.
8. **Image:** a digest or a fixed version. Never `latest`.
9. **Network policy:** deny by default both ways, then DNS on UDP **and** TCP 53, and each dependency.
10. **Identity:** its own ServiceAccount, token not mounted unless it calls the API; then a Role with the exact verbs. No wildcard, no `cluster-admin`, no `default`.
11. **API versions:** from the sibling or the schema at the target minor, never from memory. No minor and no sibling: ask.
12. **Edge:** an Ingress or an `HTTPRoute` only when the repository shows that controller or those CRDs installed. Annotations are copied, never invented: an unknown one is ignored in silence.
13. **Secrets:** through External Secrets or Sealed Secrets, never `data:` in git.

A live look (`api-resources`, `get ingressclass`) needs `--context=<ctx>` the user confirms in this session.

## 4. Check the render

```bash
SCAN="$(mktemp -d "${TMPDIR:-/tmp}/k8s.XXXXXX")"; TARGET_MINOR="<the minor from § 1>"
export KUBECONFIG="$SCAN/empty.kubeconfig"; : > "$KUBECONFIG"
bash .claude/skills/k8s-render-scan/scripts/render.sh . --out="$SCAN" --kube-version="$TARGET_MINOR"
bash .claude/skills/k8s-render-scan/scripts/render-json.sh "$SCAN"     # the JSON the next three read, when yq is absent
bash .claude/skills/k8s-api-version-scan/scripts/apiversion.sh "$SCAN" --target="$TARGET_MINOR"
bash .claude/skills/k8s-availability-scan/scripts/availability.sh "$SCAN" --repo=.
bash .claude/skills/k8s-wiring-scan/scripts/wiring.sh "$SCAN" --repo=.
```

Every environment renders, every object is read, and no row names the new objects, or each is fixed or argued. Then `@k8s-reviewer` reads the render and gives its verdict. Dry runs and rollouts only on a scratch kind cluster with its own kubeconfig. A tool that did not run is `UNVERIFIED`. Applying to a cluster is the user's step.

Then: one line in `ai/dynamic/changelog.md` and `ai/status.md`, the rollout and rollback in `ai/runbooks/deployment.md`, the service in `ai/architecture.md`.

## 5. Output

```
Generated: <path: file, file, …>   mirrored: <sibling>   target: <minor> (<file:line>)
Checks: render <n> environments · api versions <rows, objects read n/n> · availability <rows> · wiring <rows> · dev rollout <… | UNVERIFIED (no confirmed cluster)>
1 identity and privilege   MET | UNMET  <file and field>
2 resources and floor      …            <requests, limit, floor and its source, budget, shutdown sum>
3 secrets                  …
4 network policy           …            <deny by default; DNS and each dependency>
5 pinned and bounded       …            <image, API versions, maximum, worst case>
VERDICT: PRODUCTION-GRADE | NOT-PRODUCTION-GRADE — unmet: <controls> · blockers: <n>
```

**PRODUCTION-GRADE** needs all five met, the render checked and `@k8s-reviewer`'s own PRODUCTION-GRADE. Otherwise it is not done, and says what is missing. A manifest that merely applies is not enough. A control whose owner pack is missing prints `LISTED (<pack> pack not installed: k rows)`.

See also `ai/patterns/zero-downtime-deploys.md`, `@kubernetes-architect` for questions about the whole cluster, `/audit-iam` for the cloud role behind the ServiceAccount.
